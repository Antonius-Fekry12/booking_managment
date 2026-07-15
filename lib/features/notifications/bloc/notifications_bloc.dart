// lib/features/notifications/bloc/notifications_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/windows_notification_service.dart';

// ─── Events ─────────────────────────────────────────────────────────────────

abstract class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

class LoadNotifications extends NotificationsEvent {}

class MarkNotificationRead extends NotificationsEvent {
  final int id;
  const MarkNotificationRead(this.id);
  @override
  List<Object?> get props => [id];
}

class MarkAllNotificationsRead extends NotificationsEvent {}

class AddNotification extends NotificationsEvent {
  final String title;
  final String message;
  final String type; // new_booking | payment_added | booking_cancelled | reminder_2days | reminder_1day
  final int? bookingId;

  const AddNotification({
    required this.title,
    required this.message,
    required this.type,
    this.bookingId,
  });

  @override
  List<Object?> get props => [title, message, type, bookingId];
}

class CheckAndSendReminders extends NotificationsEvent {}

// ─── State ───────────────────────────────────────────────────────────────────

enum NotificationsStatus { initial, loading, success, failure }

class NotificationsState extends Equatable {
  final NotificationsStatus status;
  final List<Notification> notifications;
  final int unreadCount;
  final String? errorMessage;

  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.notifications = const [],
    this.unreadCount = 0,
    this.errorMessage,
  });

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<Notification>? notifications,
    int? unreadCount,
    String? errorMessage,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, notifications, unreadCount, errorMessage];
}

// ─── BLoC ────────────────────────────────────────────────────────────────────

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final AppDatabase _db = sl<AppDatabase>();

  NotificationsBloc() : super(const NotificationsState()) {
    on<LoadNotifications>(_onLoad);
    on<MarkNotificationRead>(_onMarkRead);
    on<MarkAllNotificationsRead>(_onMarkAllRead);
    on<AddNotification>(_onAdd);
    on<CheckAndSendReminders>(_onCheckReminders);
  }

  Future<void> _onLoad(
    LoadNotifications event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(status: NotificationsStatus.loading));
    try {
      final notifications = await _db.getRecentNotifications();
      final unread = await _db.getUnreadNotificationsCount();
      emit(state.copyWith(
        status: NotificationsStatus.success,
        notifications: notifications,
        unreadCount: unread,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NotificationsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onMarkRead(
    MarkNotificationRead event,
    Emitter<NotificationsState> emit,
  ) async {
    await _db.markNotificationAsRead(event.id);
    add(LoadNotifications());
  }

  Future<void> _onMarkAllRead(
    MarkAllNotificationsRead event,
    Emitter<NotificationsState> emit,
  ) async {
    await _db.markAllNotificationsAsRead();
    add(LoadNotifications());
  }

  Future<void> _onAdd(
    AddNotification event,
    Emitter<NotificationsState> emit,
  ) async {
    await _db.insertNotification(NotificationsTableCompanion.insert(
      title: event.title,
      message: event.message,
      type: event.type,
      bookingId: Value(event.bookingId),
    ));
    add(LoadNotifications());
  }

  Future<void> _onCheckReminders(
    CheckAndSendReminders event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      // Read preferences
      final rem2Str = await _db.getSetting('reminder_2days');
      final rem1Str = await _db.getSetting('reminder_1day');
      final send2Days = rem2Str != 'false';
      final send1Day = rem1Str != 'false';

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final allBookings = await _db.getAllBookings();
      for (final booking in allBookings) {
        if (booking.isCancelled) continue;

        final bookingDay = DateTime(
          booking.bookingDate.year,
          booking.bookingDate.month,
          booking.bookingDate.day,
        );
        final daysUntil = bookingDay.difference(today).inDays;

        if (send2Days && daysUntil == 2) {
          // Insert in-app notification if not yet done
          final inAppSent = await _db.hasReminderNotificationBeenSent(booking.id, 'reminder_2days');
          if (!inAppSent) {
            await _db.insertNotification(NotificationsTableCompanion.insert(
              title: 'تذكير: حجز بعد يومين',
              message: 'الحجز رقم ${booking.bookingNumber} موعده بعد يومين',
              type: 'reminder_2days',
              bookingId: Value(booking.id),
            ));
          }

          // Send Windows toast if not yet sent (independent check)
          final toastSent = await _db.hasReminderWinToastBeenSent(booking.id, 'reminder_2days');
          if (!toastSent) {
            sl<WindowsNotificationService>().sendReminder(
              title: '⏰ تذكير: حجز بعد يومين',
              body: 'الحجز رقم ${booking.bookingNumber} — موعده بعد يومين',
              bookingId: booking.id,
            );
            await _db.markWinToastSent(booking.id, 'reminder_2days');
          }
        }

        if (send1Day && daysUntil == 1) {
          // Insert in-app notification if not yet done
          final inAppSent = await _db.hasReminderNotificationBeenSent(booking.id, 'reminder_1day');
          if (!inAppSent) {
            await _db.insertNotification(NotificationsTableCompanion.insert(
              title: 'تذكير: حجز غداً',
              message: 'الحجز رقم ${booking.bookingNumber} موعده غداً',
              type: 'reminder_1day',
              bookingId: Value(booking.id),
            ));
          }

          // Send Windows toast if not yet sent (independent check)
          final toastSent = await _db.hasReminderWinToastBeenSent(booking.id, 'reminder_1day');
          if (!toastSent) {
            sl<WindowsNotificationService>().sendReminder(
              title: '⏰ تذكير: حجز غداً',
              body: 'الحجز رقم ${booking.bookingNumber} — موعده غداً',
              bookingId: booking.id,
            );
            await _db.markWinToastSent(booking.id, 'reminder_1day');
          }
        }
      }
      add(LoadNotifications());
    } catch (e) {
      emit(state.copyWith(
        status: NotificationsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}
