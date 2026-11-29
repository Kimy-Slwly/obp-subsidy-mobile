import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';
import 'firebase_service.dart';

class NotificationService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Real-time stream of `notifications` where `userID == uid` (newest first).
  Stream<List<NotificationModel>> watchUserNotifications({
    required String uid,
    String? driverID,
  }) {
    if (!FirebaseService.isInitialized || uid.trim().isEmpty) {
      return Stream.value(const <NotificationModel>[]);
    }

    final keys = <String>{
      uid.trim(),
      if (driverID != null && driverID.trim().isNotEmpty) driverID.trim(),
    }.toList();

    final Query<Map<String, dynamic>> query = keys.length == 1
        ? _firestore
            .collection('notifications')
            .where('userID', isEqualTo: keys.first)
        : _firestore
            .collection('notifications')
            .where('userID', whereIn: keys);

    return query.snapshots().map<List<NotificationModel>>((snapshot) {
      final list = snapshot.docs
          .map<NotificationModel>(
            (doc) => NotificationModel.fromMap(doc.id, doc.data()),
          )
          .toList();

      list.sort((a, b) => b.dateSent.compareTo(a.dateSent));
      return list;
    }).handleError((error) {
      debugPrint('[NotificationService] Error streaming notifications: $error');
    });
  }

  /// Real-time stream of unread notification count (`notifications` where `userID == uid` and `isRead == false`).
  Stream<int> watchUnreadCount({
    required String uid,
    String? driverID,
  }) {
    return watchUserNotifications(uid: uid, driverID: driverID)
        .map<int>((list) => list.where((n) => !n.isRead).length);
  }

  Future<void> markAsRead(String notificationId) async {
    if (!FirebaseService.isInitialized || notificationId.trim().isEmpty) return;
    try {
      await _firestore
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint('[NotificationService] Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead({
    required String uid,
    String? driverID,
  }) async {
    if (!FirebaseService.isInitialized || uid.trim().isEmpty) return;

    final keys = <String>{
      uid.trim(),
      if (driverID != null && driverID.trim().isNotEmpty) driverID.trim(),
    }.toList();

    try {
      final query = await (keys.length == 1
              ? _firestore
                  .collection('notifications')
                  .where('userID', isEqualTo: keys.first)
              : _firestore
                  .collection('notifications')
                  .where('userID', whereIn: keys))
          .get();

      final batch = _firestore.batch();
      for (final doc in query.docs) {
        if (doc.data()['isRead'] != true) {
          batch.update(doc.reference, {'isRead': true});
        }
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[NotificationService] Error batch marking notifications as read: $e');
    }
  }
}
