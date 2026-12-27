import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/localization/language_controller.dart';

enum NotificationCategory {
  all('All'),
  quota('Quota & Claims'),
  maintenance('Maintenance'),
  system('System');

  final String label;
  const NotificationCategory(this.label);

  static NotificationCategory fromType(String? type) {
    final t = type?.trim().toLowerCase() ?? '';
    if (t.contains('maint')) {
      return NotificationCategory.maintenance;
    }
    if (t.contains('sys')) {
      return NotificationCategory.system;
    }
    return NotificationCategory.quota;
  }
}

enum NotificationPriority {
  low,
  normal,
  high;

  static NotificationPriority fromTypeAndMessage(String type, String message) {
    final combined = '$type $message'.toLowerCase();
    if (combined.contains('anomaly') ||
        combined.contains('reject') ||
        combined.contains('warning') ||
        combined.contains('alert')) {
      return NotificationPriority.high;
    }
    if (combined.contains('system') || combined.contains('info')) {
      return NotificationPriority.low;
    }
    return NotificationPriority.normal;
  }
}

/// Firestore `notifications` document model:
/// Fields: notificationID, userID, claimID, message, type, dateSent, isRead
class NotificationModel {
  final String notificationID;
  final String userID;
  final String claimID;
  final String message;
  final String type;
  final DateTime dateSent;
  final bool isRead;

  const NotificationModel({
    required this.notificationID,
    required this.userID,
    required this.claimID,
    required this.message,
    required this.type,
    required this.dateSent,
    required this.isRead,
  });

  // Compatibility getters for UI
  String get id => notificationID;
  String get userId => userID;
  String? get claimId => claimID.isNotEmpty ? claimID : null;
  DateTime get createdAt => dateSent;
  NotificationCategory get category => NotificationCategory.fromType(type);
  NotificationPriority get priority =>
      NotificationPriority.fromTypeAndMessage(type, message);

  String get title {
    final t = type.trim().toLowerCase();
    if (t.contains('anomaly')) return tr('notif_title_anomaly');
    if (t.contains('approved')) return tr('notif_title_approved');
    if (t.contains('rejected')) return tr('notif_title_rejected');
    if (t.contains('claim')) {
      return claimID.isNotEmpty
          ? tr('notif_title_claim_id', params: {'id': claimID})
          : tr('notif_title_claim_update');
    }
    if (t.contains('quota')) return tr('notif_title_quota');
    if (t.contains('maint')) return tr('notif_title_maintenance');
    return type.isNotEmpty ? type : tr('notif_title_default');
  }

  String get timeAgo {
    final diff = DateTime.now().difference(dateSent);
    if (diff.inMinutes < 1) return tr('time_just_now');
    if (diff.inMinutes < 60) {
      return tr('time_m_ago', params: {'n': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24) {
      return tr('time_h_ago', params: {'n': '${diff.inHours}'});
    }
    if (diff.inDays < 7) {
      return tr('time_d_ago', params: {'n': '${diff.inDays}'});
    }
    return '${dateSent.day.toString().padLeft(2, '0')}/${dateSent.month.toString().padLeft(2, '0')}/${dateSent.year}';
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      notificationID: notificationID,
      userID: userID,
      claimID: claimID,
      message: message,
      type: type,
      dateSent: dateSent,
      isRead: isRead ?? this.isRead,
    );
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw == null) return DateTime.now();
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    try {
      return (raw as dynamic).toDate() as DateTime;
    } catch (_) {
      return DateTime.now();
    }
  }

  factory NotificationModel.fromMap(String docId, Map<String, dynamic> data) {
    final resolvedId = (data['notificationID'] as String?)?.trim();
    return NotificationModel(
      notificationID:
          (resolvedId != null && resolvedId.isNotEmpty) ? resolvedId : docId,
      userID: (data['userID'] as String?)?.trim() ??
          (data['userId'] as String?)?.trim() ??
          '',
      claimID: (data['claimID'] as String?)?.trim() ??
          (data['claimId'] as String?)?.trim() ??
          '',
      message: (data['message'] as String?)?.trim() ?? '',
      type: (data['type'] as String?)?.trim() ?? 'claim_update',
      dateSent: _parseDate(data['dateSent'] ?? data['createdAt']),
      isRead: data['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'notificationID': notificationID,
      'userID': userID,
      'claimID': claimID,
      'message': message,
      'type': type,
      'dateSent': FieldValue.serverTimestamp(),
      'isRead': isRead,
    };
  }
}
