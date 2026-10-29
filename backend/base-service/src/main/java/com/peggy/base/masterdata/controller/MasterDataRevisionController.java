package com.peggy.base.masterdata.controller;

import com.peggy.base.masterdata.dto.MasterDataRevisionDTO;
import com.peggy.base.masterdata.service.MasterDataRevisionService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Master data version history and 1-tap rollback (merchants, categories, institutions).
 */
@RestController
@RequestMapping("/api/masterdata/revisions")
@RequiredArgsConstructor
public class MasterDataRevisionController {

	private final MasterDataRevisionService revisionService;

	/** Latest revisions across all entities, optionally filtered by entity type. */
	@GetMapping
	public BaseResponse<List<MasterDataRevisionDTO>> recent(
			@RequestParam(required = false) String type,
			@RequestParam(defaultValue = "50") int limit) {
		return BaseResponse.ok(revisionService.recent(type, limit));
	}

	/** Full revision history of one entity, newest first. */
	@GetMapping("/{type}/{entityId}")
	public BaseResponse<List<MasterDataRevisionDTO>> history(@PathVariable String type, @PathVariable Long entityId) {
		return BaseResponse.ok(revisionService.history(type, entityId));
	}

	/** Restores the entity to the snapshot stored in the given revision. */
	@PostMapping("/{revisionId}/rollback")
	public BaseResponse<MasterDataRevisionDTO> rollback(
			@PathVariable String revisionId,
			@RequestHeader(value = "X-User-Id", required = false) String actorId) {
		return BaseResponse.ok(revisionService.rollback(revisionId, actorId));
	}
}
