package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.conditions.query.LambdaQueryChainWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.dto.MasterDataRevisionDTO;
import com.peggy.base.masterdata.entity.MasterDataRevision;
import com.peggy.base.masterdata.mapper.MasterDataRevisionMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Types;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;

/**
 * Version history and 1-tap rollback for merchants, categories and institutions.
 *
 * <p>Every admin write stores the full business-field snapshot as a new immutable
 * revision. Rollback restores a chosen snapshot (including un-deleting a removed
 * row) and itself appends a ROLLBACK revision, so history is never rewritten and a
 * rollback can in turn be rolled back.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class MasterDataRevisionService {

	public static final String MERCHANT = "MERCHANT";
	public static final String CATEGORY = "CATEGORY";
	public static final String INSTITUTION = "INSTITUTION";

	public static final String BASELINE = "BASELINE";
	public static final String CREATE = "CREATE";
	public static final String UPDATE = "UPDATE";
	public static final String DELETE = "DELETE";
	public static final String ROLLBACK = "ROLLBACK";

	private static final int MAX_LIST = 200;

	/** Restorable column definition: snapshot key, SQL column, SQL type. */
	private record Col(String key, String column, int sqlType) {}

	private static final Map<String, String> TABLES = Map.of(
			MERCHANT, "merchants",
			CATEGORY, "categories",
			INSTITUTION, "institutions");

	private static final Map<String, List<Col>> COLUMNS = Map.of(
			MERCHANT, List.of(
					new Col("userId", "user_id", Types.BIGINT),
					new Col("name", "name", Types.VARCHAR),
					new Col("normalizedName", "normalized_name", Types.VARCHAR),
					new Col("iconLogo", "icon_logo", Types.VARCHAR),
					new Col("categoryId", "category_id", Types.BIGINT),
					new Col("subcategoryId", "subcategory_id", Types.BIGINT),
					new Col("isVerified", "is_verified", Types.BOOLEAN),
					new Col("popularityScore", "popularity_score", Types.INTEGER),
					new Col("countryId", "country_id", Types.BIGINT)),
			CATEGORY, List.of(
					new Col("name", "name", Types.VARCHAR),
					new Col("type", "type", Types.VARCHAR),
					new Col("svgPath", "svg_path", Types.VARCHAR),
					new Col("sortOrder", "sort_order", Types.INTEGER)),
			INSTITUTION, List.of(
					new Col("name", "name", Types.VARCHAR),
					new Col("code", "code", Types.VARCHAR),
					new Col("type", "type", Types.VARCHAR),
					new Col("itemOrder", "item_order", Types.INTEGER),
					new Col("iconLogo", "icon_logo", Types.VARCHAR)));

	private final MasterDataRevisionMapper mapper;
	private final JdbcTemplate jdbcTemplate;
	private final ObjectMapper objectMapper;

	// ------------------------------------------------------------------ recording

	/**
	 * Records a change. Never throws: history failure must not block the admin write.
	 *
	 * @param before entity state before the change (null on create)
	 * @param after  entity state after the change (null on delete)
	 */
	public void recordChange(String type, Long entityId, String action, Object before, Object after, String actorId) {
		try {
			ensureBaseline(type, entityId, before, actorId);
			Object state = DELETE.equals(action) ? before : after;
			if (state == null) {
				return;
			}
			append(type, entityId, action, toSnapshot(state), actorId, null, null);
		} catch (Exception ex) {
			log.warn("Master data revision not recorded for {} {}: {}", type, entityId, ex.getMessage());
		}
	}

	/** Existing rows pre-date revision tracking: capture their pre-change state once. */
	private void ensureBaseline(String type, Long entityId, Object before, String actorId) {
		if (before == null || latest(type, entityId) != null) {
			return;
		}
		append(type, entityId, BASELINE, toSnapshot(before), actorId, "State before version tracking", null);
	}

	private MasterDataRevision append(String type, Long entityId, String action, ObjectNode snapshot,
			String actorId, String reason, Integer rolledBackFrom) {
		MasterDataRevision previous = latest(type, entityId);
		MasterDataRevision rev = new MasterDataRevision();
		rev.setEntityType(type);
		rev.setEntityId(entityId);
		rev.setRevisionNo(previous == null ? 1 : previous.getRevisionNo() + 1);
		rev.setAction(action);
		rev.setSnapshot(snapshot.toString());
		rev.setChangedFields(toJson(diff(previous == null ? null : readNode(previous.getSnapshot()), snapshot)));
		rev.setActorId(actorId == null || actorId.isBlank() ? "admin" : actorId);
		rev.setReason(reason);
		rev.setRolledBackFromRevision(rolledBackFrom);
		mapper.insert(rev);
		return rev;
	}

	// ------------------------------------------------------------------- reading

	public List<MasterDataRevisionDTO> history(String type, Long entityId) {
		String t = normalizeType(type);
		List<MasterDataRevision> rows = query()
				.eq(MasterDataRevision::getEntityType, t)
				.eq(MasterDataRevision::getEntityId, entityId)
				.orderByDesc(MasterDataRevision::getRevisionNo)
				.list();
		return toDtos(rows);
	}

	/** Most recent revisions across all entities, optionally filtered by type. */
	public List<MasterDataRevisionDTO> recent(String type, int limit) {
		var q = query();
		if (type != null && !type.isBlank()) {
			q.eq(MasterDataRevision::getEntityType, normalizeType(type));
		}
		int size = Math.max(1, Math.min(limit, MAX_LIST));
		List<MasterDataRevision> rows = q.orderByDesc(MasterDataRevision::getCreateTime)
				.last("LIMIT " + size)
				.list();
		return toDtos(rows);
	}

	// ------------------------------------------------------------------ rollback

	/**
	 * Restores the snapshot stored in the given revision. Appends a ROLLBACK revision.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRevisionDTO rollback(String revisionId, String actorId) {
		MasterDataRevision target = mapper.selectById(revisionId);
		if (target == null) {
			throw new BusinessException("REVISION_NOT_FOUND", "Revision not found: " + revisionId);
		}
		String type = target.getEntityType();
		Long entityId = target.getEntityId();
		String table = TABLES.get(type);
		List<Col> cols = COLUMNS.get(type);
		if (table == null) {
			throw new BusinessException("INVALID_ENTITY_TYPE", "Unsupported entity type: " + type);
		}

		List<Integer> deletedFlags = jdbcTemplate.queryForList(
				"SELECT COALESCE(deleted, 0) FROM " + table + " WHERE id = ?", Integer.class, entityId);
		if (deletedFlags.isEmpty()) {
			throw new BusinessException("ENTITY_NOT_FOUND", "Entity row no longer exists: " + entityId);
		}
		boolean currentlyDeleted = deletedFlags.get(0) != 0;

		MasterDataRevision latest = latest(type, entityId);
		JsonNode targetSnapshot = readNode(target.getSnapshot());
		if (!currentlyDeleted && latest != null && targetSnapshot.equals(readNode(latest.getSnapshot()))) {
			throw new BusinessException("ALREADY_CURRENT", "Selected revision already matches the live definition");
		}

		StringBuilder sql = new StringBuilder("UPDATE ").append(table).append(" SET ");
		List<Object> args = new ArrayList<>();
		List<Integer> argTypes = new ArrayList<>();
		for (Col c : cols) {
			sql.append(c.column()).append(" = ?, ");
			args.add(extract(targetSnapshot.get(c.key()), c.sqlType()));
			argTypes.add(c.sqlType());
		}
		sql.append("deleted = 0, update_time = NOW() WHERE id = ?");
		args.add(entityId);
		argTypes.add(Types.BIGINT);
		int[] types = argTypes.stream().mapToInt(Integer::intValue).toArray();
		jdbcTemplate.update(sql.toString(), args.toArray(), types);

		MasterDataRevision rev = append(type, entityId, ROLLBACK, (ObjectNode) targetSnapshot.deepCopy(),
				actorId, "Restored revision " + target.getRevisionNo(), target.getRevisionNo());
		return toDtos(List.of(rev)).get(0);
	}

	// ------------------------------------------------------------------- helpers

	private LambdaQueryChainWrapper<MasterDataRevision> query() {
		return new LambdaQueryChainWrapper<>(mapper);
	}

	private MasterDataRevision latest(String type, Long entityId) {
		return query()
				.eq(MasterDataRevision::getEntityType, type)
				.eq(MasterDataRevision::getEntityId, entityId)
				.orderByDesc(MasterDataRevision::getRevisionNo)
				.last("LIMIT 1")
				.one();
	}

	private String normalizeType(String type) {
		String t = type == null ? "" : type.trim().toUpperCase();
		if (!TABLES.containsKey(t)) {
			throw new BusinessException("INVALID_ENTITY_TYPE", "Entity type must be MERCHANT, CATEGORY or INSTITUTION");
		}
		return t;
	}

	private ObjectNode toSnapshot(Object entity) {
		ObjectNode node = objectMapper.valueToTree(entity);
		node.remove(List.of("id", "createTime", "updateTime", "deleted"));
		return node;
	}

	private JsonNode readNode(String json) {
		try {
			return objectMapper.readTree(json);
		} catch (Exception ex) {
			throw new BusinessException("REVISION_CORRUPT", "Revision snapshot unreadable");
		}
	}

	private String toJson(Object value) {
		try {
			return objectMapper.writeValueAsString(value);
		} catch (Exception ex) {
			return "[]";
		}
	}

	private List<String> parseFields(String json) {
		try {
			return objectMapper.readValue(json == null ? "[]" : json, new TypeReference<List<String>>() {});
		} catch (Exception ex) {
			return List.of();
		}
	}

	private List<String> diff(JsonNode previous, JsonNode current) {
		TreeSet<String> changed = new TreeSet<>();
		if (previous == null) {
			current.fieldNames().forEachRemaining(changed::add);
			return new ArrayList<>(changed);
		}
		TreeSet<String> keys = new TreeSet<>();
		previous.fieldNames().forEachRemaining(keys::add);
		current.fieldNames().forEachRemaining(keys::add);
		for (String key : keys) {
			JsonNode a = previous.get(key);
			JsonNode b = current.get(key);
			boolean aNull = a == null || a.isNull();
			boolean bNull = b == null || b.isNull();
			if (aNull != bNull || (!aNull && !a.equals(b))) {
				changed.add(key);
			}
		}
		return new ArrayList<>(changed);
	}

	private Object extract(JsonNode node, int sqlType) {
		if (node == null || node.isNull()) {
			return null;
		}
		return switch (sqlType) {
			case Types.BIGINT -> node.asLong();
			case Types.INTEGER -> node.asInt();
			case Types.BOOLEAN -> node.asBoolean();
			default -> node.asText();
		};
	}

	private List<MasterDataRevisionDTO> toDtos(List<MasterDataRevision> rows) {
		Map<String, Integer> newest = new LinkedHashMap<>();
		List<MasterDataRevisionDTO> out = new ArrayList<>();
		for (MasterDataRevision r : rows) {
			MasterDataRevisionDTO dto = new MasterDataRevisionDTO();
			dto.setId(r.getId());
			dto.setEntityType(r.getEntityType());
			dto.setEntityId(String.valueOf(r.getEntityId()));
			dto.setRevisionNo(r.getRevisionNo());
			dto.setAction(r.getAction());
			dto.setSnapshot(readNode(r.getSnapshot()));
			dto.setChangedFields(parseFields(r.getChangedFields()));
			dto.setActorId(r.getActorId());
			dto.setReason(r.getReason());
			dto.setRolledBackFromRevision(r.getRolledBackFromRevision());
			dto.setCreatedAt(r.getCreateTime());
			Integer max = newest.computeIfAbsent(r.getEntityType() + ":" + r.getEntityId(), k -> {
				MasterDataRevision l = latest(r.getEntityType(), r.getEntityId());
				return l == null ? 0 : l.getRevisionNo();
			});
			dto.setLatest(max.equals(r.getRevisionNo()));
			out.add(dto);
		}
		return out;
	}
}
