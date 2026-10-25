package com.peggy.business.dataquality.checker;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.historicalbalance.entity.HistoricalBalanceJob;
import com.peggy.business.historicalbalance.entity.PocketBalanceSnapshot;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.mapper.HistoricalBalanceJobMapper;
import com.peggy.business.historicalbalance.mapper.PocketBalanceSnapshotMapper;
import com.peggy.business.historicalbalance.mapper.PocketOpeningBalanceMapper;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.*;

/**
 * Validates integrity of historical daily balance snapshots, stale flags, and reconstruction jobs.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SnapshotIntegrityChecker implements DataQualityChecker {

	private final PocketMapper pocketMapper;
	private final PocketBalanceSnapshotMapper snapshotMapper;
	private final PocketOpeningBalanceMapper openingBalanceMapper;
	private final HistoricalBalanceJobMapper jobMapper;
	private final ObjectMapper objectMapper;

	@Override
	public String getCheckCode() {
		return "SNAPSHOT_INTEGRITY";
	}

	@Override
	public String getDescription() {
		return "Detects missing daily balance snapshots, stale historical checkpoints, and failed reconstruction jobs.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		// 1. Check for failed historical balance jobs
		LambdaQueryWrapper<HistoricalBalanceJob> jobWrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			jobWrapper.eq(HistoricalBalanceJob::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			jobWrapper.eq(HistoricalBalanceJob::getPocketId, scopeId);
		}
		jobWrapper.eq(HistoricalBalanceJob::getStatus, "FAILED")
				.orderByDesc(HistoricalBalanceJob::getCreateTime)
				.last("LIMIT 50");
		List<HistoricalBalanceJob> failedJobs = jobMapper.selectList(jobWrapper);

		for (HistoricalBalanceJob job : failedJobs) {
			String dedup = "SNAPSHOT_JOB_FAILED_" + job.getId();
			findings.add(DataQualityFindingDTO.builder()
					.issueCode("SNAPSHOT_RECONSTRUCTION_FAILED")
					.severity("HIGH")
					.scopeType("POCKET")
					.scopeId(job.getPocketId())
					.userId(job.getUserId())
					.resourceType("JOB")
					.resourceId(String.valueOf(job.getId()))
					.deduplicationKey(dedup)
					.title("Historical Balance Reconstruction Job Failed")
					.description(String.format("Snapshot job #%d (%s) failed from %s to %s: %s",
							job.getId(), job.getJobType(), job.getFromDate(), job.getToDate(),
							job.getErrorMessage() != null ? job.getErrorMessage() : "Unknown error"))
					.details(createJsonDetails("jobId", job.getId(), "jobType", job.getJobType(),
							"pocketId", job.getPocketId(), "fromDate", job.getFromDate(), "toDate", job.getToDate(),
							"errorMessage", job.getErrorMessage()))
					.build());
		}

		// 2. Check for stale snapshots
		LambdaQueryWrapper<PocketBalanceSnapshot> staleWrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			staleWrapper.eq(PocketBalanceSnapshot::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			staleWrapper.eq(PocketBalanceSnapshot::getPocketId, scopeId);
		}
		staleWrapper.eq(PocketBalanceSnapshot::getIsStale, 1)
				.orderByDesc(PocketBalanceSnapshot::getSnapshotDate)
				.last("LIMIT 100");
		List<PocketBalanceSnapshot> staleSnapshots = snapshotMapper.selectList(staleWrapper);

		// Group stale snapshots by pocket to avoid spamming
		Map<Long, List<PocketBalanceSnapshot>> staleByPocket = new HashMap<>();
		for (PocketBalanceSnapshot s : staleSnapshots) {
			staleByPocket.computeIfAbsent(s.getPocketId(), k -> new ArrayList<>()).add(s);
		}

		for (Map.Entry<Long, List<PocketBalanceSnapshot>> entry : staleByPocket.entrySet()) {
			Long pocketId = entry.getKey();
			List<PocketBalanceSnapshot> list = entry.getValue();
			String dedup = "SNAPSHOT_STALE_POCKET_" + pocketId;

			Pocket pocket = pocketMapper.selectById(pocketId);
			String pocketName = pocket != null ? pocket.getName() : "Pocket #" + pocketId;
			Long pocketUserId = pocket != null ? pocket.getUserId() : userId;

			findings.add(DataQualityFindingDTO.builder()
					.issueCode("SNAPSHOT_STALE_PENDING")
					.severity("MEDIUM")
					.scopeType("POCKET")
					.scopeId(pocketId)
					.userId(pocketUserId)
					.resourceType("SNAPSHOT")
					.resourceId(String.valueOf(pocketId))
					.deduplicationKey(dedup)
					.title("Stale Balance Snapshots Awaiting Rebuild")
					.description(String.format("Pocket '%s' has %d stale snapshot checkpoint(s) after backdated transactions.",
							pocketName, list.size()))
					.details(createJsonDetails("pocketId", pocketId, "staleCount", list.size(),
							"earliestStaleDate", list.get(list.size() - 1).getSnapshotDate(),
							"latestStaleDate", list.get(0).getSnapshotDate()))
					.build());
		}

		// 3. Check for missing daily snapshots in the last 14 days for pockets with opening balances
		LambdaQueryWrapper<Pocket> pocketWrapper = new LambdaQueryWrapper<>();
		if (userId != null) {
			pocketWrapper.eq(Pocket::getUserId, userId);
		}
		if ("POCKET".equalsIgnoreCase(scopeType) && scopeId != null) {
			pocketWrapper.eq(Pocket::getId, scopeId);
		}
		List<Pocket> pockets = pocketMapper.selectList(pocketWrapper);

		LocalDate yesterday = LocalDate.now().minusDays(1);
		LocalDate checkStart = yesterday.minusDays(13); // check last 14 days

		for (Pocket p : pockets) {
			// Find opening balance
			Optional<PocketOpeningBalance> opening = openingBalanceMapper.selectList(new LambdaQueryWrapper<PocketOpeningBalance>()
							.eq(PocketOpeningBalance::getPocketId, p.getId())
							.le(PocketOpeningBalance::getEffectiveDate, yesterday)
							.orderByDesc(PocketOpeningBalance::getEffectiveDate)
							.last("LIMIT 1"))
					.stream().findFirst();

			if (opening.isEmpty()) {
				// No opening balance; historical snapshots cannot be strictly verified
				continue;
			}

			LocalDate effectiveStart = opening.get().getEffectiveDate().isAfter(checkStart)
					? opening.get().getEffectiveDate()
					: checkStart;

			if (effectiveStart.isAfter(yesterday)) {
				continue;
			}

			// Load snapshots in range
			List<PocketBalanceSnapshot> existingSnapshots = snapshotMapper.selectList(new LambdaQueryWrapper<PocketBalanceSnapshot>()
					.eq(PocketBalanceSnapshot::getPocketId, p.getId())
					.ge(PocketBalanceSnapshot::getSnapshotDate, effectiveStart)
					.le(PocketBalanceSnapshot::getSnapshotDate, yesterday));

			Set<LocalDate> recordedDates = new HashSet<>();
			for (PocketBalanceSnapshot s : existingSnapshots) {
				recordedDates.add(s.getSnapshotDate());
			}

			List<LocalDate> missingDates = new ArrayList<>();
			LocalDate cur = effectiveStart;
			while (!cur.isAfter(yesterday)) {
				if (!recordedDates.contains(cur)) {
					missingDates.add(cur);
				}
				cur = cur.plusDays(1);
			}

			if (!missingDates.isEmpty()) {
				String dedup = "SNAPSHOT_MISSING_" + p.getId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("SNAPSHOT_MISSING_RANGE")
						.severity("LOW")
						.scopeType("POCKET")
						.scopeId(p.getId())
						.userId(p.getUserId())
						.resourceType("SNAPSHOT")
						.resourceId(String.valueOf(p.getId()))
						.deduplicationKey(dedup)
						.title("Missing Daily Balance Snapshots")
						.description(String.format("Pocket '%s' is missing %d daily snapshot checkpoints between %s and %s.",
								p.getName(), missingDates.size(), effectiveStart, yesterday))
						.details(createJsonDetails("pocketId", p.getId(), "missingCount", missingDates.size(),
								"sampleMissingDates", missingDates.stream().limit(5).map(LocalDate::toString).toList()))
						.build());
			}
		}

		return findings;
	}

	private String createJsonDetails(Object... keyValues) {
		try {
			Map<String, Object> map = new LinkedHashMap<>();
			for (int i = 0; i < keyValues.length; i += 2) {
				if (i + 1 < keyValues.length) {
					map.put(String.valueOf(keyValues[i]), keyValues[i + 1]);
				}
			}
			return objectMapper.writeValueAsString(map);
		} catch (Exception e) {
			return "{}";
		}
	}
}
