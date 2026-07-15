// lib/core/services/windows_notification_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:local_notifier/local_notifier.dart';

/// Sends native Windows toast notifications for booking reminders.
class WindowsNotificationService {

  WindowsNotificationService();

  /// Called once at app startup. Reads user preferences, then sends
  /// Windows toast notifications for bookings that are 1 or 2 days away.
  Future<void> checkAndNotify() async {
    // No-op: handled by NotificationsBloc CheckAndSendReminders at launch to prevent race condition.
  }

  Future<void> sendReminder({
    required String title,
    required String body,
    required int bookingId,
  }) async {
    if (!Platform.isWindows) return;
    try {
      if (kDebugMode) debugPrint('[WindowsNotificationService] Sending Reminder toast: $title');
      await _sendToast(
        id: 'reminder_${bookingId}_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('[WindowsNotificationService] ERROR in sendReminder: $e');
    }
  }

  Future<void> sendBookingCreated({
    required String bookingNumber,
    required int bookingId,
  }) async {
    if (!Platform.isWindows) return;
    try {
      if (kDebugMode) debugPrint('[WindowsNotificationService] Sending BookingCreated toast for $bookingNumber');
      await _sendToast(
        id: 'new_booking_$bookingId',
        title: '✅ تم إنشاء حجز جديد',
        body: 'الحجز رقم $bookingNumber تم تسجيله بنجاح',
      );
    } catch (e) {
      debugPrint('[WindowsNotificationService] ERROR in sendBookingCreated: $e');
    }
  }

  Future<void> sendBookingCancelled({
    required int bookingId,
    required String reason,
  }) async {
    if (!Platform.isWindows) return;
    try {
      if (kDebugMode) debugPrint('[WindowsNotificationService] Sending BookingCancelled toast for ID $bookingId');
      await _sendToast(
        id: 'cancelled_$bookingId',
        title: '❌ تم إلغاء حجز',
        body: 'السبب: $reason',
      );
    } catch (e) {
      debugPrint('[WindowsNotificationService] ERROR in sendBookingCancelled: $e');
    }
  }

  Future<void> _sendToast({
    required String id,
    required String title,
    required String body,
  }) async {
    try {
      if (kDebugMode) debugPrint('[WindowsNotificationService] Creating LocalNotification (id: $id, title: $title)');
      final notification = LocalNotification(
        identifier: id,
        title: title,
        body: body,
      );
      
      notification.onShow = () {
        if (kDebugMode) debugPrint('[WindowsNotificationService] Toast displayed successfully: $id');
      };
      
      notification.onClick = () {
        if (kDebugMode) debugPrint('[WindowsNotificationService] User clicked toast: $id');
      };

      notification.onClickAction = (index) {
        if (kDebugMode) debugPrint('[WindowsNotificationService] User clicked action at index $index on toast $id');
      };

      await notification.show();
      if (kDebugMode) debugPrint('[WindowsNotificationService] notification.show() future completed.');
    } catch (e) {
      debugPrint('[WindowsNotificationService] ERROR displaying toast: $e');
    }
  }
}
