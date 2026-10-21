package com.peggy.business.pocket.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.contact.entity.Activity;
import com.peggy.business.contact.mapper.ActivityMapper;
import com.peggy.business.pocket.dto.AdminPocketSummaryDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.web.bind.annotation.*;

import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Admin moderation and oversight endpoints for shared pockets and communications.
 */
@Slf4j
@RestController
@RequestMapping({"/api/v1/admin/pockets", "/api/pockets/admin"})
@RequiredArgsConstructor
public class AdminPocketController {

	private final PocketMapper pocketMapper;
	private final PocketUserMapper pocketUserMapper;
	private final ActivityMapper activityMapper;
	private final PocketService pocketService;

	@Lazy
	private final UserClient userClient;

	// In-memory registry of administrative pocket moderation statuses (ACTIVE, FROZEN, ARCHIVED)
	private static final Map<Long, String> POCKET_STATUS_REGISTRY = new ConcurrentHashMap<>();

	@GetMapping
	public BaseResponse<Map<String, Object>> listPockets(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "15") long size,
			@RequestParam(required = false) String search,
			@RequestParam(required = false) String status) {

		Page<Pocket> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<Pocket> query = new LambdaQueryWrapper<>();
		if (search != null && !search.isBlank()) {
			query.like(Pocket::getName, search);
		}
		query.orderByDesc(Pocket::getId);

		Page<Pocket> pocketPage = pocketMapper.selectPage(pageParam, query);
		List<AdminPocketSummaryDTO> dtos = new ArrayList<>();

		for (Pocket p : pocketPage.getRecords()) {
			String currentStatus = POCKET_STATUS_REGISTRY.getOrDefault(p.getId(), "ACTIVE");
			if (status != null && !status.isBlank() && !status.equalsIgnoreCase(currentStatus)) {
				continue;
			}

			// Count collaborators
			Long memberCount = pocketUserMapper.selectCount(
					new LambdaQueryWrapper<PocketUser>().eq(PocketUser::getPocketId, p.getId())
			);
			int totalMembers = (memberCount != null ? memberCount.intValue() : 0) + 1; // plus owner

			// Count activities
			Long activityCount = activityMapper.selectCount(
					new LambdaQueryWrapper<Activity>().eq(Activity::getPocketId, p.getId())
			);

			// Owner details
			String ownerName = "User " + p.getUserId();
			String ownerEmail = "user" + p.getUserId() + "@peggy.app";
			try {
				if (userClient != null && p.getUserId() != null) {
					BaseResponse<UserDto> userRes = userClient.getById(p.getUserId());
					if (userRes != null && userRes.getData() != null) {
						UserDto u = userRes.getData();
						if (u.getEmail() != null && !u.getEmail().isBlank()) {
							ownerEmail = u.getEmail();
							int atIdx = ownerEmail.indexOf('@');
							if (atIdx > 0) {
								ownerName = ownerEmail.substring(0, atIdx);
							}
						}
					}
				}
			} catch (Exception e) {
				log.debug("User client lookup fallback for user id {}: {}", p.getUserId(), e.getMessage());
			}

			dtos.add(AdminPocketSummaryDTO.builder()
					.id(p.getId())
					.userId(p.getUserId())
					.ownerName(ownerName)
					.ownerEmail(ownerEmail)
					.name(p.getName())
					.type(p.getType())
					.balance(p.getBalance())
					.currency(p.getCurrency() != null ? p.getCurrency() : "IDR")
					.memberCount(totalMembers)
					.activityCount(activityCount != null ? activityCount.intValue() : 0)
					.status(currentStatus)
					.createTime(p.getCreateTime())
					.build());
		}

		Map<String, Object> result = new HashMap<>();
		result.put("records", dtos);
		result.put("total", pocketPage.getTotal());
		result.put("page", pocketPage.getCurrent());
		result.put("size", pocketPage.getSize());
		result.put("pages", pocketPage.getPages());
		return BaseResponse.ok(result);
	}

	@PutMapping("/{id}/status")
	public BaseResponse<Map<String, Object>> updateStatus(
			@PathVariable Long id,
			@RequestParam String status) {
		Pocket p = pocketMapper.selectById(id);
		if (p == null) {
			return BaseResponse.error("Pocket not found: " + id);
		}

		String normalized = status.toUpperCase();
		if (!normalized.equals("ACTIVE") && !normalized.equals("FROZEN") && !normalized.equals("ARCHIVED")) {
			return BaseResponse.error("Invalid status: " + status + ". Expected ACTIVE, FROZEN, or ARCHIVED.");
		}

		POCKET_STATUS_REGISTRY.put(id, normalized);
		log.info("Admin updated pocket {} status to {}", id, normalized);

		Map<String, Object> resp = new HashMap<>();
		resp.put("pocketId", id);
		resp.put("status", normalized);
		return BaseResponse.ok(resp);
	}

	@DeleteMapping("/activities/{activityId}")
	public BaseResponse<Void> deleteActivity(@PathVariable Long activityId) {
		Activity act = activityMapper.selectById(activityId);
		if (act != null) {
			activityMapper.deleteById(activityId);
			log.info("Admin moderated and deleted activity id: {}", activityId);
		}
		return BaseResponse.ok(null);
	}
}
