package com.peggy.business.conversation.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.Comment;
import com.peggy.business.contact.entity.CommentMention;
import com.peggy.business.contact.entity.Reaction;
import com.peggy.business.contact.mapper.CommentMapper;
import com.peggy.business.contact.mapper.CommentMentionMapper;
import com.peggy.business.contact.mapper.ReactionMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.conversation.dto.*;
import com.peggy.business.conversation.service.ConversationService;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.stream.PocketStreamManager;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ConversationServiceImpl implements ConversationService {

	private final CommentMapper commentMapper;
	private final CommentMentionMapper commentMentionMapper;
	private final ReactionMapper reactionMapper;
	private final PocketMapper pocketMapper;
	private final PocketUserMapper pocketUserMapper;
	private final PocketRoleMapper pocketRoleMapper;
	private final TransactionMapper transactionMapper;
	private final NotificationService notificationService;
	private final RecentInteractionService recentInteractionService;

	@Lazy
	private final UserClient userClient;

	@Lazy
	private final PocketStreamManager pocketStreamManager;

	private static final Pattern MENTION_PATTERN = Pattern.compile("@(\\w+)");

	@Override
	public ConversationDTO getTransactionConversation(Long transactionId, Long currentUserId) {
		Transaction tx = requireTransactionAccessible(transactionId, currentUserId);
		Long pocketId = tx.getPocketId();

		List<Comment> allComments = commentMapper.selectAllByTarget("TRANSACTION", transactionId);
		List<Reaction> allReactions = reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.eq(Reaction::getTargetType, "TRANSACTION")
						.eq(Reaction::getTargetId, transactionId)
		);

		return buildConversationDTO("TRANSACTION", transactionId, pocketId, allComments, allReactions, currentUserId);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public CommentDTO addTransactionComment(Long transactionId, Long currentUserId, PostCommentRequest request) {
		Transaction tx = requireTransactionAccessible(transactionId, currentUserId);
		Long pocketId = tx.getPocketId();

		return createCommentInternal(
				"TRANSACTION",
				transactionId,
				pocketId,
				currentUserId,
				request.getContent(),
				request.getParentId(),
				request.getMentionedUserIds(),
				tx
		);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public ReactionSummaryDTO toggleTransactionReaction(Long transactionId, Long currentUserId, String reactionType) {
		Transaction tx = requireTransactionAccessible(transactionId, currentUserId);
		Long pocketId = tx.getPocketId();

		ReactionSummaryDTO summary = toggleReactionInternal("TRANSACTION", transactionId, pocketId, currentUserId, reactionType);

		// Notify transaction owner if someone else reacted
		if (summary.isUserReacted() && !Objects.equals(tx.getUserId(), currentUserId)) {
			Map<Long, UserInfo> profiles = resolveUserProfiles(Collections.singleton(currentUserId));
			UserInfo actor = profiles.getOrDefault(currentUserId, new UserInfo("User " + currentUserId, "US-" + currentUserId, null, null));
			String txTitle = tx.getMerchantName() != null && !tx.getMerchantName().isBlank()
					? tx.getMerchantName()
					: "Transaction #" + tx.getId();

			try {
				notificationService.dispatch(NotificationEvent.builder()
						.notificationType("TRANSACTION_REACTION")
						.category("TRANSACTION")
						.priority("NORMAL")
						.actorType("USER")
						.actorId(currentUserId)
						.referenceType("POCKET")
						.referenceId(pocketId)
						.recipientUserIds(Collections.singletonList(tx.getUserId()))
						.templateKey("transaction.reaction")
						.templateParams(Map.of(
								"txTitle", txTitle,
								"actorName", actor.name,
								"reactionType", reactionType
						))
						.defaultTitle("Reaction on transaction")
						.defaultBody(actor.name + " reacted " + reactionType + " to \"" + txTitle + "\"")
						.idempotencyKey("tx_reaction_" + transactionId + "_" + currentUserId)
						.build());
			} catch (Exception e) {
				log.warn("Failed to dispatch reaction notification: {}", e.getMessage());
			}
		}

		return summary;
	}

	@Override
	public List<ReactionSummaryDTO> getTransactionReactions(Long transactionId, Long currentUserId) {
		requireTransactionAccessible(transactionId, currentUserId);
		List<Reaction> reactions = reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.eq(Reaction::getTargetType, "TRANSACTION")
						.eq(Reaction::getTargetId, transactionId)
		);
		return aggregateReactions(reactions, currentUserId);
	}

	@Override
	public ConversationDTO getPocketDiscussion(Long pocketId, Long currentUserId, int page, int size) {
		requirePocketAccess(currentUserId, pocketId);

		List<Comment> allComments = commentMapper.selectAllByTarget("POCKET", pocketId);
		List<Reaction> allReactions = reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.eq(Reaction::getTargetType, "POCKET")
						.eq(Reaction::getTargetId, pocketId)
		);

		return buildConversationDTO("POCKET", pocketId, pocketId, allComments, allReactions, currentUserId);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public CommentDTO postPocketDiscussion(Long pocketId, Long currentUserId, PostCommentRequest request) {
		requirePocketAccess(currentUserId, pocketId);

		return createCommentInternal(
				"POCKET",
				pocketId,
				pocketId,
				currentUserId,
				request.getContent(),
				request.getParentId(),
				request.getMentionedUserIds(),
				null
		);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public CommentDTO addReply(Long parentCommentId, Long currentUserId, PostCommentRequest request) {
		Comment parent = commentMapper.selectRawById(parentCommentId);
		if (parent == null) {
			throw new BusinessException("COMMENT_NOT_FOUND", "Parent comment not found: " + parentCommentId);
		}

		requirePocketAccess(currentUserId, parent.getPocketId());

		// Enforce 1-level reply structure: if parent already has parentId, attach to root
		Long effectiveParentId = parent.getParentId() != null ? parent.getParentId() : parent.getId();

		return createCommentInternal(
				parent.getTargetType(),
				parent.getTargetId(),
				parent.getPocketId(),
				currentUserId,
				request.getContent(),
				effectiveParentId,
				request.getMentionedUserIds(),
				null
		);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public void deleteComment(Long commentId, Long currentUserId) {
		Comment comment = commentMapper.selectRawById(commentId);
		if (comment == null) {
			throw new BusinessException("COMMENT_NOT_FOUND", "Comment not found: " + commentId);
		}

		Pocket pocket = pocketMapper.selectById(comment.getPocketId());
		boolean isAuthor = Objects.equals(comment.getAuthorUserId(), currentUserId);
		boolean isPocketOwner = pocket != null && Objects.equals(pocket.getUserId(), currentUserId);

		if (!isAuthor && !isPocketOwner) {
			throw new BusinessException("NOT_AUTHORIZED", "Not authorized to delete this comment");
		}

		// Soft delete to maintain reply thread integrity
		comment.setDeleted(1);
		comment.setUpdateTime(LocalDateTime.now());
		commentMapper.updateById(comment);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public ReactionSummaryDTO toggleCommentReaction(Long commentId, Long currentUserId, String reactionType) {
		Comment comment = commentMapper.selectRawById(commentId);
		if (comment == null) {
			throw new BusinessException("COMMENT_NOT_FOUND", "Comment not found: " + commentId);
		}

		requirePocketAccess(currentUserId, comment.getPocketId());

		return toggleReactionInternal("COMMENT", commentId, comment.getPocketId(), currentUserId, reactionType);
	}

	@Override
	public List<PocketMemberCandidateDTO> listPocketMembers(Long pocketId, Long currentUserId) {
		Pocket pocket = requirePocketAccess(currentUserId, pocketId);

		List<PocketUser> memberships = pocketUserMapper.selectList(
				new LambdaQueryWrapper<PocketUser>()
						.eq(PocketUser::getPocketId, pocketId)
						.eq(PocketUser::getDeleted, 0)
		);

		Set<Long> userIds = new HashSet<>();
		userIds.add(pocket.getUserId());
		for (PocketUser pu : memberships) {
			userIds.add(pu.getUserId());
		}

		Map<Long, UserInfo> profiles = resolveUserProfiles(userIds);

		// Fetch roles
		Map<Long, String> roleNames = new HashMap<>();
		List<PocketRole> roles = pocketRoleMapper.selectList(
				new LambdaQueryWrapper<PocketRole>().eq(PocketRole::getPocketId, pocketId)
		);
		for (PocketRole r : roles) {
			roleNames.put(r.getId(), r.getName());
		}

		List<PocketMemberCandidateDTO> result = new ArrayList<>();

		// Add owner
		UserInfo ownerInfo = profiles.getOrDefault(pocket.getUserId(), new UserInfo("Owner", "US-" + pocket.getUserId(), null, null));
		result.add(PocketMemberCandidateDTO.builder()
				.userId(pocket.getUserId())
				.name(ownerInfo.name)
				.userCode(ownerInfo.code)
				.email(ownerInfo.email)
				.avatarUrl(ownerInfo.avatar)
				.role("Owner")
				.isOwner(true)
				.build());

		// Add collaborators
		for (PocketUser pu : memberships) {
			if (Objects.equals(pu.getUserId(), pocket.getUserId())) {
				continue;
			}
			UserInfo uInfo = profiles.getOrDefault(pu.getUserId(), new UserInfo("User " + pu.getUserId(), "US-" + pu.getUserId(), null, null));
			String roleName = roleNames.getOrDefault(pu.getRoleId(), "Member");
			result.add(PocketMemberCandidateDTO.builder()
					.userId(pu.getUserId())
					.name(uInfo.name)
					.userCode(uInfo.code)
					.email(uInfo.email)
					.avatarUrl(uInfo.avatar)
					.role(roleName)
					.isOwner(false)
					.build());
		}

		return result;
	}

	// ==================== INTERNAL HELPER METHODS ====================

	private CommentDTO createCommentInternal(
			String targetType,
			Long targetId,
			Long pocketId,
			Long authorUserId,
			String content,
			Long parentId,
			List<Long> explicitMentionedUserIds,
			Transaction optTx
	) {
		Pocket pocket = pocketMapper.selectById(pocketId);
		String pocketName = pocket != null ? pocket.getName() : "Pocket";

		LocalDateTime now = LocalDateTime.now();

		Comment comment = new Comment();
		comment.setPocketId(pocketId);
		comment.setTargetType(targetType);
		comment.setTargetId(targetId);
		comment.setParentId(parentId);
		comment.setAuthorUserId(authorUserId);
		comment.setContent(content);
		comment.setDeleted(0);
		comment.setCreateTime(now);
		comment.setUpdateTime(now);
		comment.setCreatedAt(now);

		commentMapper.insert(comment);

		// Resolve eligible pocket members for mentions
		Set<Long> eligibleMemberIds = getPocketMemberIds(pocketId);

		// Combine explicit and text mentions
		Set<Long> finalMentionedUserIds = new HashSet<>();
		if (explicitMentionedUserIds != null) {
			for (Long uid : explicitMentionedUserIds) {
				if (eligibleMemberIds.contains(uid)) {
					finalMentionedUserIds.add(uid);
				}
			}
		}

		// Also extract @mentions from text if matching pocket member user codes or names
		Map<Long, UserInfo> eligibleProfiles = resolveUserProfiles(eligibleMemberIds);
		Matcher matcher = MENTION_PATTERN.matcher(content);
		List<CommentMention> mentionEntities = new ArrayList<>();

		while (matcher.find()) {
			String tag = matcher.group(1);
			for (Map.Entry<Long, UserInfo> entry : eligibleProfiles.entrySet()) {
				Long uid = entry.getKey();
				UserInfo u = entry.getValue();
				if (tag.equalsIgnoreCase(u.name) || tag.equalsIgnoreCase(u.code) || ("US" + uid).equalsIgnoreCase(tag)) {
					finalMentionedUserIds.add(uid);
					CommentMention cm = new CommentMention();
					cm.setCommentId(comment.getId());
					cm.setPocketId(pocketId);
					cm.setMentionedUserId(uid);
					cm.setMentionText("@" + tag);
					cm.setStartIndex(matcher.start());
					cm.setEndIndex(matcher.end());
					cm.setCreateTime(now);
					mentionEntities.add(cm);
					break;
				}
			}
		}

		// Save structured mentions for explicitly provided IDs not caught by regex
		for (Long uid : finalMentionedUserIds) {
			boolean alreadyCreated = mentionEntities.stream().anyMatch(m -> m.getMentionedUserId().equals(uid));
			if (!alreadyCreated) {
				UserInfo u = eligibleProfiles.getOrDefault(uid, new UserInfo("User " + uid, "US-" + uid, null, null));
				CommentMention cm = new CommentMention();
				cm.setCommentId(comment.getId());
				cm.setPocketId(pocketId);
				cm.setMentionedUserId(uid);
				cm.setMentionText("@" + u.name);
				cm.setCreateTime(now);
				mentionEntities.add(cm);
			}
		}

		for (CommentMention cm : mentionEntities) {
			commentMentionMapper.insert(cm);
		}

		// Resolve author profile
		UserInfo author = eligibleProfiles.getOrDefault(authorUserId, new UserInfo("User " + authorUserId, "US-" + authorUserId, null, null));
		String snippet = truncate(content, 60);

		// 1. Notify mentioned members
		for (Long mentionedId : finalMentionedUserIds) {
			if (Objects.equals(mentionedId, authorUserId)) {
				continue;
			}
			try {
				notificationService.dispatch(NotificationEvent.builder()
						.notificationType("POCKET_MEMBER_MENTIONED")
						.category("CHAT")
						.priority("HIGH")
						.actorType("USER")
						.actorId(authorUserId)
						.referenceType("POCKET")
						.referenceId(pocketId)
						.recipientUserIds(Collections.singletonList(mentionedId))
						.templateKey("pocket.member_mentioned")
						.templateParams(Map.of(
								"pocketName", pocketName,
								"actorName", author.name,
								"commentSnippet", snippet
						))
						.defaultTitle("Mentioned in " + pocketName)
						.defaultBody(author.name + " mentioned you: \"" + snippet + "\"")
						.idempotencyKey("mention_" + comment.getId() + "_" + mentionedId)
						.build());
			} catch (Exception e) {
				log.warn("Failed to dispatch mention notification: {}", e.getMessage());
			}
		}

		// 2. Notify parent author if this is a reply (and not self, and not already mentioned)
		if (parentId != null) {
			Comment parent = commentMapper.selectRawById(parentId);
			if (parent != null && !Objects.equals(parent.getAuthorUserId(), authorUserId) && !finalMentionedUserIds.contains(parent.getAuthorUserId())) {
				try {
					notificationService.dispatch(NotificationEvent.builder()
							.notificationType("POCKET_COMMENT_REPLY")
							.category("CHAT")
							.priority("NORMAL")
							.actorType("USER")
							.actorId(authorUserId)
							.referenceType("POCKET")
							.referenceId(pocketId)
							.recipientUserIds(Collections.singletonList(parent.getAuthorUserId()))
							.templateKey("pocket.comment_reply")
							.templateParams(Map.of(
									"pocketName", pocketName,
									"actorName", author.name,
									"commentSnippet", snippet
							))
							.defaultTitle("New reply in " + pocketName)
							.defaultBody(author.name + " replied: \"" + snippet + "\"")
							.idempotencyKey("reply_" + comment.getId() + "_" + parent.getAuthorUserId())
							.build());
				} catch (Exception e) {
					log.warn("Failed to dispatch reply notification: {}", e.getMessage());
				}
			}
		}

		// 3. Notify transaction creator if on a transaction and top-level comment (and not self, not mentioned)
		if ("TRANSACTION".equals(targetType) && parentId == null) {
			Transaction tx = optTx != null ? optTx : transactionMapper.selectById(targetId);
			if (tx != null && !Objects.equals(tx.getUserId(), authorUserId) && !finalMentionedUserIds.contains(tx.getUserId())) {
				String txTitle = tx.getMerchantName() != null && !tx.getMerchantName().isBlank()
						? tx.getMerchantName()
						: "Transaction #" + tx.getId();
				try {
					notificationService.dispatch(NotificationEvent.builder()
							.notificationType("TRANSACTION_COMMENT")
							.category("TRANSACTION")
							.priority("NORMAL")
							.actorType("USER")
							.actorId(authorUserId)
							.referenceType("POCKET")
							.referenceId(pocketId)
							.recipientUserIds(Collections.singletonList(tx.getUserId()))
							.templateKey("transaction.new_comment")
							.templateParams(Map.of(
									"txTitle", txTitle,
									"actorName", author.name,
									"commentSnippet", snippet
							))
							.defaultTitle("Comment on your transaction")
							.defaultBody(author.name + " commented: \"" + snippet + "\"")
							.idempotencyKey("tx_comment_" + comment.getId() + "_" + tx.getUserId())
							.build());
				} catch (Exception e) {
					log.warn("Failed to dispatch transaction comment notification: {}", e.getMessage());
				}
			}
		}

		// Record recent interaction with pocket members
		for (Long otherId : eligibleMemberIds) {
			if (!Objects.equals(otherId, authorUserId)) {
				try {
					recentInteractionService.recordInteraction(authorUserId, otherId, InteractionEventType.SHARED_POCKET_ACTIVITY);
				} catch (Exception ignored) {
				}
			}
		}

		List<MentionDTO> mentionDTOs = mentionEntities.stream().map(m -> MentionDTO.builder()
				.userId(m.getMentionedUserId())
				.username(m.getMentionText())
				.startIndex(m.getStartIndex())
				.endIndex(m.getEndIndex())
				.build()
		).collect(Collectors.toList());

		return CommentDTO.builder()
				.id(comment.getId())
				.targetType(targetType)
				.targetId(targetId)
				.pocketId(pocketId)
				.parentId(parentId)
				.authorUserId(authorUserId)
				.authorName(author.name)
				.authorUserCode(author.code)
				.authorAvatarUrl(author.avatar)
				.content(content)
				.deleted(false)
				.createdAt(now)
				.reactions(new ArrayList<>())
				.mentions(mentionDTOs)
				.replies(new ArrayList<>())
				.repliesCount(0)
				.build();
	}

	private ReactionSummaryDTO toggleReactionInternal(
			String targetType,
			Long targetId,
			Long pocketId,
			Long currentUserId,
			String reactionType
	) {
		String safeType = reactionType != null ? reactionType.trim() : "👍";

		LambdaQueryWrapper<Reaction> qw = new LambdaQueryWrapper<Reaction>()
				.eq(Reaction::getTargetType, targetType)
				.eq(Reaction::getTargetId, targetId)
				.eq(Reaction::getUserId, currentUserId);

		Reaction existing = reactionMapper.selectOne(qw);
		boolean userReacted;

		LocalDateTime now = LocalDateTime.now();

		if (existing != null) {
			if (safeType.equals(existing.getReactionType())) {
				// Toggle off
				reactionMapper.deleteById(existing.getId());
				userReacted = false;
			} else {
				// Switch reaction
				existing.setReactionType(safeType);
				existing.setCreateTime(now);
				reactionMapper.updateById(existing);
				userReacted = true;
			}
		} else {
			// Add new reaction
			Reaction r = new Reaction();
			r.setTargetType(targetType);
			r.setTargetId(targetId);
			r.setPocketId(pocketId);
			r.setUserId(currentUserId);
			r.setReactionType(safeType);
			r.setCreateTime(now);
			r.setCreatedAt(now);
			reactionMapper.insert(r);
			userReacted = true;
		}

		// Calculate stats for this reaction type
		List<Reaction> allReactionsForType = reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.eq(Reaction::getTargetType, targetType)
						.eq(Reaction::getTargetId, targetId)
						.eq(Reaction::getReactionType, safeType)
		);

		Set<Long> reactorUserIds = allReactionsForType.stream().map(Reaction::getUserId).collect(Collectors.toSet());
		Map<Long, UserInfo> profiles = resolveUserProfiles(reactorUserIds);

		List<ReactorDTO> reactors = allReactionsForType.stream().map(r -> {
			UserInfo u = profiles.getOrDefault(r.getUserId(), new UserInfo("User " + r.getUserId(), "US-" + r.getUserId(), null, null));
			return ReactorDTO.builder()
					.userId(r.getUserId())
					.name(u.name)
					.userCode(u.code)
					.avatarUrl(u.avatar)
					.build();
		}).collect(Collectors.toList());

		return ReactionSummaryDTO.builder()
				.reactionType(safeType)
				.count(allReactionsForType.size())
				.userReacted(userReacted)
				.reactors(reactors)
				.build();
	}

	private ConversationDTO buildConversationDTO(
			String targetType,
			Long targetId,
			Long pocketId,
			List<Comment> allComments,
			List<Reaction> allReactions,
			Long currentUserId
	) {
		Set<Long> userIds = new HashSet<>();
		allComments.forEach(c -> userIds.add(c.getAuthorUserId()));
		allReactions.forEach(r -> userIds.add(r.getUserId()));

		// Fetch reactions on comments
		List<Long> commentIds = allComments.stream().map(Comment::getId).toList();
		List<Reaction> commentReactions = commentIds.isEmpty() ? Collections.emptyList() : reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.eq(Reaction::getTargetType, "COMMENT")
						.in(Reaction::getTargetId, commentIds)
		);
		commentReactions.forEach(cr -> userIds.add(cr.getUserId()));

		// Fetch structured mentions
		List<CommentMention> allMentions = commentIds.isEmpty() ? Collections.emptyList() : commentMentionMapper.selectList(
				new LambdaQueryWrapper<CommentMention>().in(CommentMention::getCommentId, commentIds)
		);
		allMentions.forEach(m -> userIds.add(m.getMentionedUserId()));

		Map<Long, UserInfo> profiles = resolveUserProfiles(userIds);

		// Group reactions on comments by commentId
		Map<Long, List<Reaction>> reactionsByComment = commentReactions.stream()
				.collect(Collectors.groupingBy(Reaction::getTargetId));

		// Group mentions by commentId
		Map<Long, List<CommentMention>> mentionsByComment = allMentions.stream()
				.collect(Collectors.groupingBy(CommentMention::getCommentId));

		// Build DTOs for each comment
		Map<Long, CommentDTO> commentMap = new HashMap<>();
		List<CommentDTO> topLevelComments = new ArrayList<>();

		for (Comment c : allComments) {
			UserInfo author = profiles.getOrDefault(c.getAuthorUserId(), new UserInfo("User " + c.getAuthorUserId(), "US-" + c.getAuthorUserId(), null, null));
			boolean isDeleted = c.getDeleted() != null && c.getDeleted() == 1;
			String displayContent = isDeleted ? "[Comment deleted]" : c.getContent();

			List<Reaction> cReactions = reactionsByComment.getOrDefault(c.getId(), Collections.emptyList());
			List<ReactionSummaryDTO> cReactionSummaries = aggregateReactions(cReactions, currentUserId, profiles);

			List<CommentMention> cMentions = mentionsByComment.getOrDefault(c.getId(), Collections.emptyList());
			List<MentionDTO> cMentionDTOs = cMentions.stream().map(m -> MentionDTO.builder()
					.userId(m.getMentionedUserId())
					.username(m.getMentionText())
					.startIndex(m.getStartIndex())
					.endIndex(m.getEndIndex())
					.build()
			).collect(Collectors.toList());

			CommentDTO dto = CommentDTO.builder()
					.id(c.getId())
					.targetType(c.getTargetType())
					.targetId(c.getTargetId())
					.pocketId(c.getPocketId())
					.parentId(c.getParentId())
					.authorUserId(c.getAuthorUserId())
					.authorName(isDeleted ? "Deleted Member" : author.name)
					.authorUserCode(isDeleted ? "" : author.code)
					.authorAvatarUrl(isDeleted ? null : author.avatar)
					.content(displayContent)
					.deleted(isDeleted)
					.createdAt(c.getCreateTime() != null ? c.getCreateTime() : c.getCreatedAt())
					.reactions(cReactionSummaries)
					.mentions(cMentionDTOs)
					.replies(new ArrayList<>())
					.repliesCount(0)
					.build();

			commentMap.put(c.getId(), dto);
		}

		// Assemble 1-level reply hierarchy
		for (Comment c : allComments) {
			CommentDTO currentDTO = commentMap.get(c.getId());
			if (c.getParentId() != null) {
				CommentDTO parentDTO = commentMap.get(c.getParentId());
				if (parentDTO != null) {
					parentDTO.getReplies().add(currentDTO);
					parentDTO.setRepliesCount(parentDTO.getReplies().size());
				} else {
					// Fallback if parent missing
					topLevelComments.add(currentDTO);
				}
			} else {
				topLevelComments.add(currentDTO);
			}
		}

		// If a parent comment is deleted and has 0 replies, filter it out; if it has replies, keep it to preserve context
		topLevelComments.removeIf(c -> c.isDeleted() && c.getReplies().isEmpty());

		// Aggregate target reactions
		List<ReactionSummaryDTO> targetReactions = aggregateReactions(allReactions, currentUserId, profiles);

		return ConversationDTO.builder()
				.targetType(targetType)
				.targetId(targetId)
				.pocketId(pocketId)
				.comments(topLevelComments)
				.reactions(targetReactions)
				.totalCommentsCount(allComments.size())
				.build();
	}

	private List<ReactionSummaryDTO> aggregateReactions(List<Reaction> reactions, Long currentUserId) {
		Set<Long> userIds = reactions.stream().map(Reaction::getUserId).collect(Collectors.toSet());
		Map<Long, UserInfo> profiles = resolveUserProfiles(userIds);
		return aggregateReactions(reactions, currentUserId, profiles);
	}

	private List<ReactionSummaryDTO> aggregateReactions(List<Reaction> reactions, Long currentUserId, Map<Long, UserInfo> profiles) {
		Map<String, List<Reaction>> byType = reactions.stream()
				.collect(Collectors.groupingBy(Reaction::getReactionType));

		List<ReactionSummaryDTO> result = new ArrayList<>();
		for (Map.Entry<String, List<Reaction>> entry : byType.entrySet()) {
			String rType = entry.getKey();
			List<Reaction> list = entry.getValue();
			boolean userReacted = list.stream().anyMatch(r -> Objects.equals(r.getUserId(), currentUserId));

			List<ReactorDTO> reactors = list.stream().map(r -> {
				UserInfo u = profiles.getOrDefault(r.getUserId(), new UserInfo("User " + r.getUserId(), "US-" + r.getUserId(), null, null));
				return ReactorDTO.builder()
						.userId(r.getUserId())
						.name(u.name)
						.userCode(u.code)
						.avatarUrl(u.avatar)
						.build();
			}).collect(Collectors.toList());

			result.add(ReactionSummaryDTO.builder()
					.reactionType(rType)
					.count(list.size())
					.userReacted(userReacted)
					.reactors(reactors)
					.build());
		}

		return result;
	}

	private Transaction requireTransactionAccessible(Long transactionId, Long currentUserId) {
		Transaction tx = transactionMapper.selectById(transactionId);
		if (tx == null) {
			throw new BusinessException("TRANSACTION_NOT_FOUND", "Transaction not found: " + transactionId);
		}

		if (tx.getPocketId() != null) {
			requirePocketAccess(currentUserId, tx.getPocketId());
		} else if (!Objects.equals(tx.getUserId(), currentUserId)) {
			throw new BusinessException("NOT_AUTHORIZED", "Not authorized to access transaction: " + transactionId);
		}

		return tx;
	}

	private Pocket requirePocketAccess(Long userId, Long pocketId) {
		Pocket pocket = pocketMapper.selectById(pocketId);
		if (pocket == null) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found: " + pocketId);
		}

		if (Objects.equals(pocket.getUserId(), userId)) {
			return pocket;
		}

		Long count = pocketUserMapper.selectCount(
				new LambdaQueryWrapper<PocketUser>()
						.eq(PocketUser::getPocketId, pocketId)
						.eq(PocketUser::getUserId, userId)
						.eq(PocketUser::getDeleted, 0)
		);

		if (count == null || count == 0) {
			throw new BusinessException("NOT_AUTHORIZED", "No access to pocket: " + pocketId);
		}

		return pocket;
	}

	private Set<Long> getPocketMemberIds(Long pocketId) {
		Set<Long> memberIds = new HashSet<>();
		Pocket pocket = pocketMapper.selectById(pocketId);
		if (pocket != null && pocket.getUserId() != null) {
			memberIds.add(pocket.getUserId());
		}

		List<PocketUser> pocketUsers = pocketUserMapper.selectList(
				new LambdaQueryWrapper<PocketUser>()
						.eq(PocketUser::getPocketId, pocketId)
						.eq(PocketUser::getDeleted, 0)
		);
		for (PocketUser pu : pocketUsers) {
			memberIds.add(pu.getUserId());
		}
		return memberIds;
	}

	private Map<Long, UserInfo> resolveUserProfiles(Set<Long> userIds) {
		Map<Long, UserInfo> map = new HashMap<>();
		if (userIds == null || userIds.isEmpty()) return map;

		for (Long uid : userIds) {
			String name = "User " + uid;
			String code = "US-" + uid;
			String avatar = null;
			String email = null;
			try {
				if (userClient != null) {
					BaseResponse<UserDto> resp = userClient.getById(uid);
					if (resp != null && resp.getData() != null) {
						UserDto u = resp.getData();
						if (u.getEmail() != null) {
							email = u.getEmail();
							name = u.getEmail().split("@")[0];
						}
					}
				}
			} catch (Exception ignored) {
			}
			map.put(uid, new UserInfo(name, code, avatar, email));
		}
		return map;
	}

	private String truncate(String text, int maxLen) {
		if (text == null) return "";
		if (text.length() <= maxLen) return text;
		return text.substring(0, maxLen) + "...";
	}

	private static class UserInfo {
		final String name;
		final String code;
		final String avatar;
		final String email;

		UserInfo(String name, String code, String avatar, String email) {
			this.name = name;
			this.code = code;
			this.avatar = avatar;
			this.email = email;
		}
	}
}
