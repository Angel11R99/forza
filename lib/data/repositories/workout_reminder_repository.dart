import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/scheduled_training_session.dart';
import '../../ui/features/profile/models/profile_settings.dart';
import '../services/local_notification_service.dart';

class WorkoutReminderSyncException implements Exception {
  const WorkoutReminderSyncException();
}

abstract interface class DeviceTimeZoneProvider {
  Future<tz.Location> getLocalLocation();
}

class PlatformDeviceTimeZoneProvider implements DeviceTimeZoneProvider {
  @override
  Future<tz.Location> getLocalLocation() async {
    timezone_data.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    return tz.getLocation(timezone.identifier);
  }
}

class WorkoutReminderRepository {
  WorkoutReminderRepository({
    LocalNotificationService? notifications,
    DeviceTimeZoneProvider? timeZoneProvider,
    void Function(String? payload)? onNotificationTap,
  }) : _notifications =
           notifications ??
           FlutterLocalNotificationService(
             onNotificationTap: onNotificationTap,
           ),
       _timeZoneProvider = timeZoneProvider ?? PlatformDeviceTimeZoneProvider(),
       _onNotificationTap = onNotificationTap;

  static const _payloadPrefix = 'forza:workout:';
  static const _nutritionPayloadPrefix = 'forza:nutrition:';
  static const _maximumScheduledReminders = 50;

  final LocalNotificationService _notifications;
  final DeviceTimeZoneProvider _timeZoneProvider;
  final void Function(String? payload)? _onNotificationTap;
  Future<void> _pendingOperation = Future<void>.value();
  bool _initialized = false;

  Future<bool> requestPermission() async {
    await _ensureInitialized();
    return _notifications.requestPermissions();
  }

  Future<void> synchronize({
    required NotificationSettings settings,
    required List<ScheduledTrainingSession> sessions,
    required String title,
    required String body,
    String mealTitle = 'FORZA · meal reminder',
    String mealBody = 'If it helps, take a moment to log a meal.',
    String hydrationTitle = 'FORZA · hydration reminder',
    String hydrationBody = 'If it helps, you can log a drink.',
    DateTime? now,
  }) {
    final operation = _pendingOperation.then(
      (_) => _synchronize(
        settings: settings,
        sessions: sessions,
        title: title,
        body: body,
        mealTitle: mealTitle,
        mealBody: mealBody,
        hydrationTitle: hydrationTitle,
        hydrationBody: hydrationBody,
        now: now ?? DateTime.now(),
      ),
    );
    _pendingOperation = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _synchronize({
    required NotificationSettings settings,
    required List<ScheduledTrainingSession> sessions,
    required String title,
    required String body,
    required String mealTitle,
    required String mealBody,
    required String hydrationTitle,
    required String hydrationBody,
    required DateTime now,
  }) async {
    await _ensureInitialized();
    await _cancelManagedNotifications();
    await _cancelNutritionNotifications();
    if (!settings.workoutReminders &&
        !settings.mealReminders &&
        !settings.hydrationReminders)
      return;
    if (!await _notifications.notificationsEnabled()) return;

    final location = await _timeZoneProvider.getLocalLocation();
    final localNow = tz.TZDateTime.from(now, location);
    try {
      if (settings.workoutReminders) {
        final upcoming =
            sessions.where((session) => session.status == 'pending').toList()
              ..sort(
                (left, right) =>
                    left.scheduledDate.compareTo(right.scheduledDate),
              );
        var scheduledCount = 0;
        for (final session in upcoming) {
          final date = session.scheduledDate;
          final scheduled = tz.TZDateTime(
            location,
            date.year,
            date.month,
            date.day,
            settings.reminderHour,
            settings.reminderMinute,
          );
          if (!scheduled.isAfter(localNow)) continue;
          final dateKey = _dateKey(date);
          await _notifications.schedule(
            id: int.parse(dateKey.replaceAll('-', '')),
            scheduledDate: scheduled,
            title: title,
            body: body,
            payload: '$_payloadPrefix$dateKey',
          );
          scheduledCount++;
          if (scheduledCount == _maximumScheduledReminders) break;
        }
      }
      if (settings.mealReminders) {
        await _scheduleNutritionType(
          type: 1,
          timeHour: settings.mealReminderHour,
          timeMinute: settings.mealReminderMinute,
          settings: settings,
          localNow: localNow,
          title: mealTitle,
          body: mealBody,
        );
      }
      if (settings.hydrationReminders) {
        await _scheduleNutritionType(
          type: 2,
          timeHour: settings.hydrationReminderHour,
          timeMinute: settings.hydrationReminderMinute,
          settings: settings,
          localNow: localNow,
          title: hydrationTitle,
          body: hydrationBody,
        );
      }
    } on Object {
      await _cancelManagedNotifications();
      await _cancelNutritionNotifications();
      rethrow;
    }
  }

  Future<void> _scheduleNutritionType({
    required int type,
    required int timeHour,
    required int timeMinute,
    required NotificationSettings settings,
    required tz.TZDateTime localNow,
    required String title,
    required String body,
  }) async {
    for (var offset = 0; offset < 8; offset++) {
      final date = tz.TZDateTime(
        localNow.location,
        localNow.year,
        localNow.month,
        localNow.day + offset,
      );
      if (!settings.reminderDays.contains(date.weekday)) continue;
      final scheduled = tz.TZDateTime(
        localNow.location,
        date.year,
        date.month,
        date.day,
        timeHour,
        timeMinute,
      );
      if (!scheduled.isAfter(localNow)) continue;
      final dateKey = _dateKey(date);
      final dayNumber = date.difference(DateTime(1970)).inDays % 10000;
      await _notifications.schedule(
        id: 1500000000 + type * 10000 + dayNumber,
        scheduledDate: scheduled,
        title: title,
        body: body,
        payload:
            '$_nutritionPayloadPrefix${type == 1 ? 'meal' : 'hydration'}:$dateKey',
      );
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _notifications.initialize();
    _initialized = true;
  }

  Future<void> _cancelManagedNotifications() async {
    await _cancelPrefix(_payloadPrefix);
  }

  Future<void> _cancelNutritionNotifications() async {
    await _cancelPrefix(_nutritionPayloadPrefix);
  }

  Future<void> _cancelPrefix(String prefix) async {
    final pending = await _notifications.pendingNotifications();
    for (final notification in pending) {
      if (notification.payload?.startsWith(prefix) ?? false) {
        await _notifications.cancel(notification.id);
      }
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
