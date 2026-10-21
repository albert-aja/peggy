import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Categories of user issues or inquiries handled by Peggy Call Center & Support.
enum TicketCategory {
  transaction,
  pocket,
  qris,
  account,
  budget,
  bug,
  other;

  String get displayName {
    switch (this) {
      case TicketCategory.transaction:
        return 'Transactions & Payments';
      case TicketCategory.pocket:
        return 'Pockets & Transfers';
      case TicketCategory.qris:
        return 'QRIS & Merchant Payment';
      case TicketCategory.account:
        return 'Account & Security';
      case TicketCategory.budget:
        return 'Budgets & Goals';
      case TicketCategory.bug:
        return 'Bug & App Glitch';
      case TicketCategory.other:
        return 'General Inquiries';
    }
  }

  IconData get icon {
    switch (this) {
      case TicketCategory.transaction:
        return Icons.receipt_long_rounded;
      case TicketCategory.pocket:
        return Icons.account_balance_wallet_rounded;
      case TicketCategory.qris:
        return Icons.qr_code_scanner_rounded;
      case TicketCategory.account:
        return Icons.security_rounded;
      case TicketCategory.budget:
        return Icons.pie_chart_rounded;
      case TicketCategory.bug:
        return Icons.bug_report_rounded;
      case TicketCategory.other:
        return Icons.help_outline_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TicketCategory.transaction:
        return Colors.blue;
      case TicketCategory.pocket:
        return Colors.teal;
      case TicketCategory.qris:
        return Colors.purple;
      case TicketCategory.account:
        return Colors.indigo;
      case TicketCategory.budget:
        return Colors.amber.shade800;
      case TicketCategory.bug:
        return Colors.red;
      case TicketCategory.other:
        return Colors.grey.shade700;
    }
  }

  static TicketCategory fromString(String? val) {
    if (val == null) return TicketCategory.other;
    switch (val.toLowerCase().trim()) {
      case 'transaction':
      case 'transactions':
        return TicketCategory.transaction;
      case 'pocket':
      case 'pockets':
        return TicketCategory.pocket;
      case 'qris':
        return TicketCategory.qris;
      case 'account':
      case 'security':
        return TicketCategory.account;
      case 'budget':
      case 'goal':
      case 'budgets':
        return TicketCategory.budget;
      case 'bug':
      case 'glitch':
        return TicketCategory.bug;
      case 'other':
      default:
        return TicketCategory.other;
    }
  }

  String toDbString() => name;
}

/// Priority tier of support issue.
enum TicketPriority {
  low,
  medium,
  high,
  urgent;

  String get displayName {
    switch (this) {
      case TicketPriority.low:
        return 'Low';
      case TicketPriority.medium:
        return 'Medium';
      case TicketPriority.high:
        return 'High';
      case TicketPriority.urgent:
        return 'Urgent';
    }
  }

  Color get color {
    switch (this) {
      case TicketPriority.low:
        return Colors.blueGrey;
      case TicketPriority.medium:
        return Colors.blue;
      case TicketPriority.high:
        return Colors.orange;
      case TicketPriority.urgent:
        return Colors.red;
    }
  }

  static TicketPriority fromString(String? val) {
    if (val == null) return TicketPriority.medium;
    switch (val.toLowerCase().trim()) {
      case 'low':
        return TicketPriority.low;
      case 'high':
        return TicketPriority.high;
      case 'urgent':
        return TicketPriority.urgent;
      case 'medium':
      default:
        return TicketPriority.medium;
    }
  }

  String toDbString() => name;
}

/// Lifecycle status of a support ticket.
enum TicketStatus {
  submitted,
  underReview,
  inProgress,
  resolved,
  closed;

  String get displayName {
    switch (this) {
      case TicketStatus.submitted:
        return 'Submitted';
      case TicketStatus.underReview:
        return 'Under Review';
      case TicketStatus.inProgress:
        return 'Agent Working';
      case TicketStatus.resolved:
        return 'Resolved';
      case TicketStatus.closed:
        return 'Closed';
    }
  }

  Color get color {
    switch (this) {
      case TicketStatus.submitted:
        return Colors.blue;
      case TicketStatus.underReview:
        return Colors.amber.shade800;
      case TicketStatus.inProgress:
        return Colors.purple;
      case TicketStatus.resolved:
        return Colors.green;
      case TicketStatus.closed:
        return Colors.grey;
    }
  }

  IconData get icon {
    switch (this) {
      case TicketStatus.submitted:
        return Icons.mark_email_read_rounded;
      case TicketStatus.underReview:
        return Icons.hourglass_top_rounded;
      case TicketStatus.inProgress:
        return Icons.support_agent_rounded;
      case TicketStatus.resolved:
        return Icons.check_circle_rounded;
      case TicketStatus.closed:
        return Icons.lock_outline_rounded;
    }
  }

  static TicketStatus fromString(String? val) {
    if (val == null) return TicketStatus.submitted;
    switch (val.toLowerCase().trim()) {
      case 'under_review':
      case 'underreview':
        return TicketStatus.underReview;
      case 'in_progress':
      case 'inprogress':
        return TicketStatus.inProgress;
      case 'resolved':
        return TicketStatus.resolved;
      case 'closed':
        return TicketStatus.closed;
      case 'submitted':
      default:
        return TicketStatus.submitted;
    }
  }

  String toDbString() {
    switch (this) {
      case TicketStatus.underReview:
        return 'under_review';
      case TicketStatus.inProgress:
        return 'in_progress';
      case TicketStatus.resolved:
        return 'resolved';
      case TicketStatus.closed:
        return 'closed';
      case TicketStatus.submitted:
      default:
        return 'submitted';
    }
  }
}

/// An individual message in a support ticket conversation thread.
class TicketMessage {
  final String id;
  final String ticketId;
  final String senderId;
  final String senderName;
  final bool isStaff;
  final String message;
  final DateTime timestamp;
  final List<String> attachments;
  final String? attachmentUrl;

  const TicketMessage({
    required this.id,
    this.ticketId = '',
    this.senderId = '',
    required this.senderName,
    required this.isStaff,
    required this.message,
    required this.timestamp,
    this.attachments = const [],
    this.attachmentUrl,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'ticket_id': ticketId,
    'sender_id': senderId,
    'sender_name': senderName,
    'is_staff': isStaff,
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    'attachments': attachments,
    'attachment_url': attachmentUrl,
  };

  factory TicketMessage.fromJson(Map<String, dynamic> json) => TicketMessage(
    id: json['id']?.toString() ?? '',
    ticketId: json['ticket_id']?.toString() ?? '',
    senderId: json['sender_id']?.toString() ?? '',
    senderName: json['sender_name'] as String? ?? 'User',
    isStaff: json['is_staff'] == true || json['is_staff'] == 1,
    message: json['message'] as String? ?? '',
    timestamp: json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
        : DateTime.now(),
    attachments: (json['attachments'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    attachmentUrl: json['attachment_url'] as String?,
  );
}

/// A structured support ticket filed by the user.
class SupportTicket {
  final String id;
  final String ticketNumber;
  final String userId;
  final String title;
  final String description;
  final TicketCategory category;
  final TicketPriority priority;
  final TicketStatus status;
  final List<TicketMessage> messages;
  final String? attachmentUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SupportTicket({
    required this.id,
    required this.ticketNumber,
    required this.userId,
    required this.title,
    required this.description,
    this.category = TicketCategory.other,
    this.priority = TicketPriority.medium,
    this.status = TicketStatus.submitted,
    this.messages = const [],
    this.attachmentUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isOpen => status != TicketStatus.resolved && status != TicketStatus.closed;
  bool get isResolved => status == TicketStatus.resolved || status == TicketStatus.closed;

  TicketMessage? get latestMessage => messages.isNotEmpty ? messages.last : null;

  bool get hasStaffReply => messages.any((m) => m.isStaff);

  String get formattedCreatedAt {
    return DateFormat('d MMM yyyy, HH:mm').format(createdAt);
  }

  String get formattedUpdatedAt {
    return DateFormat('d MMM yyyy, HH:mm').format(updatedAt);
  }

  SupportTicket copyWith({
    String? id,
    String? ticketNumber,
    String? userId,
    String? title,
    String? description,
    TicketCategory? category,
    TicketPriority? priority,
    TicketStatus? status,
    List<TicketMessage>? messages,
    String? attachmentUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupportTicket(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      messages: messages ?? this.messages,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ticket_number': ticketNumber,
    'user_id': userId,
    'title': title,
    'description': description,
    'category': category.toDbString(),
    'priority': priority.toDbString(),
    'status': status.toDbString(),
    'messages': messages.map((m) => m.toJson()).toList(),
    if (attachmentUrl != null) 'attachment_url': attachmentUrl,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory SupportTicket.fromJson(Map<String, dynamic> json) => SupportTicket(
    id: json['id']?.toString() ?? '',
    ticketNumber: json['ticket_number']?.toString() ?? '',
    userId: json['user_id']?.toString() ?? '',
    title: json['title'] as String? ?? 'Support Inquiry',
    description: json['description'] as String? ?? '',
    category: TicketCategory.fromString(json['category'] as String?),
    priority: TicketPriority.fromString(json['priority'] as String?),
    status: TicketStatus.fromString(json['status'] as String?),
    messages: (json['messages'] as List<dynamic>?)
            ?.map((m) => TicketMessage.fromJson(m as Map<String, dynamic>))
            .toList() ??
        const [],
    attachmentUrl: json['attachment_url'] as String?,
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
        : DateTime.now(),
    updatedAt: json['updated_at'] != null
        ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
        : DateTime.now(),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'ticket_number': ticketNumber,
    'user_id': userId,
    'title': title,
    'description': description,
    'category': category.toDbString(),
    'priority': priority.toDbString(),
    'status': status.toDbString(),
    'messages': jsonEncode(messages.map((m) => m.toJson()).toList()),
    'attachment_url': attachmentUrl,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory SupportTicket.fromMap(Map<String, dynamic> map) {
    List<TicketMessage> msgs = [];
    if (map['messages'] != null && map['messages'] is String && (map['messages'] as String).isNotEmpty) {
      try {
        final decoded = jsonDecode(map['messages'] as String) as List<dynamic>;
        msgs = decoded.map((m) => TicketMessage.fromJson(m as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    return SupportTicket(
      id: map['id']?.toString() ?? '',
      ticketNumber: map['ticket_number']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      title: map['title'] as String? ?? 'Support Ticket',
      description: map['description'] as String? ?? '',
      category: TicketCategory.fromString(map['category'] as String?),
      priority: TicketPriority.fromString(map['priority'] as String?),
      status: TicketStatus.fromString(map['status'] as String?),
      messages: msgs,
      attachmentUrl: map['attachment_url'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Frequently Asked Question (FAQ) item in the knowledge base.
class FaqItem {
  final String id;
  final String category;
  final String question;
  final String answer;
  final List<String> tags;
  final int helpfulVotes;
  final bool isTrending;

  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
    this.tags = const [],
    this.helpfulVotes = 0,
    this.isTrending = false,
  });

  FaqItem copyWith({
    String? id,
    String? category,
    String? question,
    String? answer,
    List<String>? tags,
    int? helpfulVotes,
    bool? isTrending,
  }) {
    return FaqItem(
      id: id ?? this.id,
      category: category ?? this.category,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      tags: tags ?? this.tags,
      helpfulVotes: helpfulVotes ?? this.helpfulVotes,
      isTrending: isTrending ?? this.isTrending,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'question': question,
    'answer': answer,
    'tags': tags,
    'helpful_votes': helpfulVotes,
    'is_trending': isTrending,
  };

  factory FaqItem.fromJson(Map<String, dynamic> json) => FaqItem(
    id: json['id']?.toString() ?? '',
    category: json['category'] as String? ?? 'general',
    question: json['question'] as String? ?? '',
    answer: json['answer'] as String? ?? '',
    tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
    helpfulVotes: (json['helpful_votes'] as num?)?.toInt() ?? 0,
    isTrending: json['is_trending'] == true,
  );
}
