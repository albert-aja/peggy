package com.peggy.business.historicalbalance.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.historicalbalance.converter.HistoricalBalanceConverter;
import com.peggy.business.historicalbalance.dto.AdminHistoricalBalanceOverviewDTO;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceDTO;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceJobDTO;
import com.peggy.business.historicalbalance.entity.HistoricalBalanceJob;
import com.peggy.business.historicalbalance.entity.PocketBalanceSnapshot;
import com.peggy.business.historicalbalance.mapper.HistoricalBalanceJobMapper;
import com.peggy.business.historicalbalance.mapper.PocketBalanceSnapshotMapper;
import com.peggy.business.historicalbalance.mapper.PocketOpeningBalanceMapper;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * Implementation of {@link BalanceSnapshotService}.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class BalanceSnapshotServiceImpl extends ServiceImpl<PocketBalanceSnapshotMapper, PocketBalanceSnapshot>
		implements BalanceSnapshotService {

	private final HistoricalBalanceJobMapper jobMapper;
	private final PocketOpeningBalanceMapper openingBalanceMapper;
	private final PocketService pocketService;
	private final HistoricalBalanceConverter converter;

	@Lazy
	private final HistoricalBalanceService historicalBalanceService;

	@Override
	public Optional<PocketBalanceSnapshot> findNearestValidSnapshot(Long pocketId, LocalDate date) {
		if (pocketId == null || date == null) {
			return Optional.empty();
		}
		PocketBalanceSnapshot snapshot = lambdaQuery()
				.eq(PocketBalanceSnapshot::getPocketId, pocketId)
				.le(PocketBalanceSnapshot::getSnapshotDate, date)
				.eq(PocketBalanceSnapshot::getIsStale, 0)
				.orderByDesc(PocketBalanceSnapshot::getSnapshotDate)
				.last("LIMIT 1")
				.one();
		return Optional.ofNullable(snapshot);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public void invalidateSnapshots(Long pocketId, LocalDate earliestDate) {
		if (pocketId == null || earliestDate == null) {
			return;
		}
		log.info("Invalidating balance snapshots for pocket {} from date {}", pocketId, earliestDate);
		lambdaUpdate()
				.eq(PocketBalanceSnapshot::getPocketId, pocketId)
				.ge(PocketBalanceSnapshot::getSnapshotDate, earliestDate)
				.set(PocketBalanceSnapshot::getIsStale, 1)
				.update();
	}

	@Override
	public HistoricalBalanceJobDTO triggerRebuild(Long userId, Long pocketId, LocalDate fromDate, LocalDate toDate) {
		if (fromDate == null) {
			fromDate = LocalDate.now().minusDays(30);
		}
		if (toDate == null || toDate.isAfter(LocalDate.now())) {
			toDate = LocalDate.now();
		}

		HistoricalBalanceJob job = new HistoricalBalanceJob();
		job.setUserId(userId);
		job.setPocketId(pocketId);
		job.setJobType("RECONSTRUCT_RANGE");
		job.setFromDate(fromDate);
		job.setToDate(toDate);
		job.setStatus("IN_PROGRESS");
		job.setTotalSnapshots((int) (toDate.toEpochDay() - fromDate.toEpochDay() + 1));
		job.setProcessedSnapshots(0);
		jobMapper.insert(job);

		try {
			rebuildPocketSnapshots(userId, pocketId, fromDate, toDate, job.getId());
		} catch (Exception e) {
			log.error("Failed to execute snapshot reconstruction job {}", job.getId(), e);
			job.setStatus("FAILED");
			job.setErrorMessage(e.getMessage());
			jobMapper.updateById(job);
		}

		return converter.toDto(jobMapper.selectById(job.getId()));
	}

	@Override
	public void rebuildPocketSnapshots(Long userId, Long pocketId, LocalDate fromDate, LocalDate toDate, Long jobId) {
		long startMs = System.currentTimeMillis();
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null) {
			return;
		}

		int processed = 0;
		LocalDate current = fromDate;
		while (!current.isAfter(toDate)) {
			try {
				HistoricalBalanceDTO balanceDto = historicalBalanceService.getHistoricalBalance(
						userId != null ? userId : pocket.getUserId(), pocketId, current);

				PocketBalanceSnapshot existing = lambdaQuery()
						.eq(PocketBalanceSnapshot::getPocketId, pocketId)
						.eq(PocketBalanceSnapshot::getSnapshotDate, current)
						.one();

				if (existing != null) {
					existing.setBalance(balanceDto.getBalance());
					existing.setCurrency(balanceDto.getCurrency());
					existing.setIsStale(0);
					existing.setReconstructedAt(LocalDateTime.now());
					updateById(existing);
				} else {
					PocketBalanceSnapshot snapshot = new PocketBalanceSnapshot();
					snapshot.setUserId(pocket.getUserId());
					snapshot.setPocketId(pocketId);
					snapshot.setSnapshotDate(current);
					snapshot.setBalance(balanceDto.getBalance());
					snapshot.setCurrency(balanceDto.getCurrency());
					snapshot.setIsStale(0);
					snapshot.setReconstructedAt(LocalDateTime.now());
					save(snapshot);
				}
				processed++;
			} catch (Exception e) {
				log.warn("Failed rebuilding snapshot for pocket {} on {}: {}", pocketId, current, e.getMessage());
			}
			current = current.plusDays(1);
		}

		if (jobId != null) {
			HistoricalBalanceJob job = jobMapper.selectById(jobId);
			if (job != null) {
				job.setStatus("COMPLETED");
				job.setProcessedSnapshots(processed);
				job.setExecutionTimeMs(System.currentTimeMillis() - startMs);
				jobMapper.updateById(job);
			}
		}
	}

	@Override
	public void generateDailySnapshotsForDate(LocalDate date) {
		log.info("Generating daily balance snapshots for date: {}", date);
		List<Pocket> pockets = pocketService.list();
		if (pockets == null || pockets.isEmpty()) {
			return;
		}

		for (Pocket pocket : pockets) {
			try {
				HistoricalBalanceDTO balanceDto = historicalBalanceService.getHistoricalBalance(
						pocket.getUserId(), pocket.getId(), date);

				PocketBalanceSnapshot existing = lambdaQuery()
						.eq(PocketBalanceSnapshot::getPocketId, pocket.getId())
						.eq(PocketBalanceSnapshot::getSnapshotDate, date)
						.one();

				if (existing != null) {
					existing.setBalance(balanceDto.getBalance());
					existing.setCurrency(balanceDto.getCurrency());
					existing.setIsStale(0);
					existing.setReconstructedAt(LocalDateTime.now());
					updateById(existing);
				} else {
					PocketBalanceSnapshot snapshot = new PocketBalanceSnapshot();
					snapshot.setUserId(pocket.getUserId());
					snapshot.setPocketId(pocket.getId());
					snapshot.setSnapshotDate(date);
					snapshot.setBalance(balanceDto.getBalance());
					snapshot.setCurrency(balanceDto.getCurrency());
					snapshot.setIsStale(0);
					snapshot.setReconstructedAt(LocalDateTime.now());
					save(snapshot);
				}
			} catch (Exception e) {
				log.warn("Error generating daily snapshot for pocket {} on date {}: {}", pocket.getId(), date, e.getMessage());
			}
		}
	}

	@Override
	public boolean hasPendingReconstruction(Long pocketId) {
		if (pocketId == null) {
			return false;
		}
		// Check for stale snapshots
		Long staleCount = lambdaQuery()
				.eq(PocketBalanceSnapshot::getPocketId, pocketId)
				.eq(PocketBalanceSnapshot::getIsStale, 1)
				.count();
		if (staleCount != null && staleCount > 0) {
			return true;
		}

		// Check for pending/in-progress jobs
		LambdaQueryWrapper<HistoricalBalanceJob> jobQuery = new LambdaQueryWrapper<>();
		jobQuery.eq(HistoricalBalanceJob::getPocketId, pocketId)
				.in(HistoricalBalanceJob::getStatus, List.of("PENDING", "IN_PROGRESS"));
		Long activeJobCount = jobMapper.selectCount(jobQuery);
		return activeJobCount != null && activeJobCount > 0;
	}

	@Override
	public AdminHistoricalBalanceOverviewDTO getAdminOverview() {
		long totalSnapshots = count();
		long staleSnapshots = lambdaQuery().eq(PocketBalanceSnapshot::getIsStale, 1).count();
		long totalOpeningBalances = openingBalanceMapper.selectCount(null);

		LambdaQueryWrapper<HistoricalBalanceJob> pendingWrapper = new LambdaQueryWrapper<>();
		pendingWrapper.in(HistoricalBalanceJob::getStatus, List.of("PENDING", "IN_PROGRESS"));
		long pendingJobs = jobMapper.selectCount(pendingWrapper);

		LambdaQueryWrapper<HistoricalBalanceJob> failedWrapper = new LambdaQueryWrapper<>();
		failedWrapper.eq(HistoricalBalanceJob::getStatus, "FAILED");
		long failedJobs = jobMapper.selectCount(failedWrapper);

		PocketBalanceSnapshot latest = lambdaQuery()
				.orderByDesc(PocketBalanceSnapshot::getSnapshotDate)
				.last("LIMIT 1")
				.one();

		return AdminHistoricalBalanceOverviewDTO.builder()
				.totalSnapshots(totalSnapshots)
				.staleSnapshots(staleSnapshots)
				.totalOpeningBalances(totalOpeningBalances)
				.pendingJobs(pendingJobs)
				.failedJobs(failedJobs)
				.latestSnapshotDate(latest != null ? latest.getSnapshotDate() : null)
				.lastSnapshotRunAt(latest != null ? latest.getCreateTime() : null)
				.build();
	}

	@Override
	public List<HistoricalBalanceJobDTO> listRecentJobs(int limit) {
		LambdaQueryWrapper<HistoricalBalanceJob> query = new LambdaQueryWrapper<>();
		query.orderByDesc(HistoricalBalanceJob::getCreateTime).last("LIMIT " + limit);
		List<HistoricalBalanceJob> jobs = jobMapper.selectList(query);
		List<HistoricalBalanceJobDTO> dtos = new ArrayList<>();
		for (HistoricalBalanceJob job : jobs) {
			HistoricalBalanceJobDTO dto = converter.toDto(job);
			if (job.getPocketId() != null) {
				Pocket pocket = pocketService.getById(job.getPocketId());
				if (pocket != null) {
					dto.setPocketName(pocket.getName());
				}
			}
			dtos.add(dto);
		}
		return dtos;
	}
}
