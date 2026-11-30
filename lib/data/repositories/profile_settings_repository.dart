import 'dart:convert';
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../ui/features/profile/models/profile_settings.dart';
import '../../domain/models/nutrition/nutrition_models.dart';
import '../database/app_database.dart' hide NutritionProfile;

enum CloudSyncFrequency { onChange, daily, weekly, monthly, manual }

abstract interface class ProfilePreferencesStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SharedProfilePreferencesStorage implements ProfilePreferencesStorage {
  SharedProfilePreferencesStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}

class ProfileSettingsRepository {
  ProfileSettingsRepository({
    ProfilePreferencesStorage? storage,
    AppDatabase? database,
  }) : _storage = storage ?? SharedProfilePreferencesStorage(),
       _nutritionDatabase =
           database ?? (storage == null ? AppDatabase.instance : null);

  static const _appPreferencesKey = 'profile_app_preferences_v1';
  static const _notificationSettingsKey = 'profile_notifications_v1';
  static const _privacySettingsKey = 'profile_privacy_v1';
  static const _nutritionProfileKey = 'nutrition_profile_v1';
  static const _syncOwnerKey = 'profile_cloud_sync_owner_v1';
  static const _lastSyncKeyPrefix = 'profile_cloud_sync_last_';
  static const _syncEnabledKeyPrefix = 'profile_cloud_sync_enabled_';
  static const _pendingSyncKeyPrefix = 'profile_cloud_sync_pending_';
  static const _syncFrequencyKeyPrefix = 'profile_cloud_sync_frequency_';
  static const _syncConsentPromptedKeyPrefix =
      'profile_cloud_sync_consent_prompted_';
  static const _nutritionSyncConsentKeyPrefix =
      'profile_cloud_sync_nutrition_consent_';
  static const _displayNameKeyPrefix = 'profile_display_name_';

  final ProfilePreferencesStorage _storage;
  final AppDatabase? _nutritionDatabase;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  Future<NutritionProfile?> loadNutritionProfile() async {
    final database = _nutritionDatabase;
    if (database != null) {
      final saved = await (database.select(
        database.nutritionProfiles,
      )..where((row) => row.id.equals('local'))).getSingleOrNull();
      if (saved != null) {
        return NutritionProfile.fromJson(
          Map<String, Object?>.from(jsonDecode(saved.profileJson) as Map),
        );
      }
      final legacy = await _read(_nutritionProfileKey);
      if (legacy == null) return null;
      final profile = NutritionProfile.fromJson(legacy);
      await _writeNutritionProfile(database, profile);
      return profile;
    }
    final json = await _read(_nutritionProfileKey);
    return json == null ? null : NutritionProfile.fromJson(json);
  }

  Future<void> saveNutritionProfile(NutritionProfile profile) async {
    if (!profile.isValid) {
      throw const FormatException('El perfil nutricional no es válido.');
    }
    final database = _nutritionDatabase;
    if (database == null) {
      await _storage.write(_nutritionProfileKey, jsonEncode(profile.toJson()));
    } else {
      await _writeNutritionProfile(database, profile);
      await _storage.write(_nutritionProfileKey, '');
    }
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> clearNutritionProfile() async {
    final database = _nutritionDatabase;
    if (database != null) {
      await (database.delete(
        database.nutritionProfiles,
      )..where((row) => row.id.equals('local'))).go();
    }
    await _storage.write(_nutritionProfileKey, '');
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> _writeNutritionProfile(
    AppDatabase database,
    NutritionProfile profile,
  ) => database
      .into(database.nutritionProfiles)
      .insertOnConflictUpdate(
        NutritionProfilesCompanion.insert(
          id: 'local',
          profileVersion: profile.version,
          profileJson: jsonEncode(profile.toJson()),
          updatedAt: profile.updatedAt.toIso8601String(),
        ),
      );

  Future<String?> loadProfileDisplayName(String uid) async {
    final value = (await _storage.read(_uidKey(_displayNameKeyPrefix, uid)))
        ?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> saveProfileDisplayName(String uid, String? name) async {
    final normalized = name?.trim();
    if (normalized != null &&
        (normalized.isEmpty || normalized.runes.length > 80)) {
      throw const FormatException('El nombre de perfil no es válido.');
    }
    await _storage.write(_uidKey(_displayNameKeyPrefix, uid), normalized ?? '');
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<bool> isCloudSyncEnabled(String uid) async =>
      (await _storage.read(_uidKey(_syncEnabledKeyPrefix, uid))) == 'true';

  Future<bool> hasPromptedForCloudSyncConsent(String uid) async =>
      (await _storage.read(_uidKey(_syncConsentPromptedKeyPrefix, uid))) ==
      'true';

  Future<void> markCloudSyncConsentPrompted(String uid) =>
      _storage.write(_uidKey(_syncConsentPromptedKeyPrefix, uid), 'true');

  Future<void> setCloudSyncEnabled(String uid, bool enabled) async {
    await _storage.write(_uidKey(_syncEnabledKeyPrefix, uid), '$enabled');
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Separate from the app-wide cloud backup consent. Nutrition remains local
  /// unless this account-specific consent is explicitly enabled.
  Future<bool> isNutritionCloudSyncEnabled(String uid) async =>
      (await _storage.read(_uidKey(_nutritionSyncConsentKeyPrefix, uid))) ==
      'true';

  Future<void> setNutritionCloudSyncEnabled(String uid, bool enabled) async {
    await _storage.write(
      _uidKey(_nutritionSyncConsentKeyPrefix, uid),
      '$enabled',
    );
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<String?> cloudSyncOwner() => _storage.read(_syncOwnerKey);

  Future<void> setCloudSyncOwner(String? uid) async {
    if (uid == null) {
      await _storage.write(_syncOwnerKey, '');
    } else {
      await _storage.write(_syncOwnerKey, uid);
    }
  }

  Future<bool> hasPendingCloudSync(String uid) async =>
      (await _storage.read(_uidKey(_pendingSyncKeyPrefix, uid))) == 'true';

  Future<void> setPendingCloudSync(String uid, bool pending) async {
    await _storage.write(_uidKey(_pendingSyncKeyPrefix, uid), '$pending');
  }

  Future<CloudSyncFrequency> cloudSyncFrequency(String uid) async {
    final value = await _storage.read(_uidKey(_syncFrequencyKeyPrefix, uid));
    return CloudSyncFrequency.values.firstWhere(
      (frequency) => frequency.name == value,
      orElse: () => CloudSyncFrequency.onChange,
    );
  }

  Future<void> setCloudSyncFrequency(
    String uid,
    CloudSyncFrequency frequency,
  ) async {
    await _storage.write(_uidKey(_syncFrequencyKeyPrefix, uid), frequency.name);
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<DateTime?> lastCloudSync(String uid) async {
    final value = await _storage.read(_uidKey(_lastSyncKeyPrefix, uid));
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> markCloudSyncCompleted(String uid, DateTime timestamp) async {
    await _storage.write(
      _uidKey(_lastSyncKeyPrefix, uid),
      timestamp.toUtc().toIso8601String(),
    );
    await setPendingCloudSync(uid, false);
  }

  String _uidKey(String prefix, String uid) =>
      '$prefix${base64Url.encode(utf8.encode(uid)).replaceAll('=', '')}';

  Future<AppPreferences> loadAppPreferences() async {
    final json = await _read(_appPreferencesKey);
    if (json == null) return const AppPreferences();
    final unit = json['weightUnit'];
    final weekStart = json['weekStartsOn'];
    final haptics = json['hapticsEnabled'];
    final showNavigationLabels = json['showNavigationLabels'];
    if (!const {'kg', 'lb'}.contains(unit) ||
        !const {'Lunes', 'Domingo'}.contains(weekStart) ||
        haptics is! bool ||
        (showNavigationLabels != null && showNavigationLabels is! bool)) {
      throw const FormatException(
        'Las preferencias de la aplicación no son válidas.',
      );
    }
    return AppPreferences(
      weightUnit: unit as String,
      weekStartsOn: weekStart as String,
      hapticsEnabled: haptics,
      showNavigationLabels: showNavigationLabels as bool? ?? true,
    );
  }

  Future<void> saveAppPreferences(AppPreferences preferences) async {
    if (!const {'kg', 'lb'}.contains(preferences.weightUnit) ||
        !const {'Lunes', 'Domingo'}.contains(preferences.weekStartsOn)) {
      throw ArgumentError('Unsupported application preference value.');
    }
    await _write(_appPreferencesKey, {
      'weightUnit': preferences.weightUnit,
      'weekStartsOn': preferences.weekStartsOn,
      'hapticsEnabled': preferences.hapticsEnabled,
      'showNavigationLabels': preferences.showNavigationLabels,
    });
  }

  Future<NotificationSettings> loadNotifications() async {
    final json = await _read(_notificationSettingsKey);
    if (json == null) return const NotificationSettings();
    final workoutReminders = json['workoutReminders'];
    final hour = json['reminderHour'];
    final minute = json['reminderMinute'];
    final mealReminders = json['mealReminders'] ?? false;
    final mealHour = json['mealReminderHour'] ?? 12;
    final mealMinute = json['mealReminderMinute'] ?? 30;
    final hydrationReminders = json['hydrationReminders'] ?? false;
    final hydrationHour = json['hydrationReminderHour'] ?? 10;
    final hydrationMinute = json['hydrationReminderMinute'] ?? 0;
    final rawDays = json['reminderDays'];
    final days = rawDays == null
        ? const {1, 2, 3, 4, 5, 6, 7}
        : rawDays is List
        ? rawDays.whereType<int>().toSet()
        : <int>{};
    final invalidDays =
        rawDays != null && (rawDays is! List || days.length != rawDays.length);
    if (workoutReminders is! bool ||
        hour is! int ||
        hour < 0 ||
        hour > 23 ||
        minute is! int ||
        minute < 0 ||
        minute > 59 ||
        mealReminders is! bool ||
        mealHour is! int ||
        mealHour < 0 ||
        mealHour > 23 ||
        mealMinute is! int ||
        mealMinute < 0 ||
        mealMinute > 59 ||
        hydrationReminders is! bool ||
        hydrationHour is! int ||
        hydrationHour < 0 ||
        hydrationHour > 23 ||
        hydrationMinute is! int ||
        hydrationMinute < 0 ||
        hydrationMinute > 59 ||
        invalidDays ||
        days.any((day) => day < 1 || day > 7)) {
      throw const FormatException(
        'Las preferencias de notificaciones no son válidas.',
      );
    }
    return NotificationSettings(
      workoutReminders: workoutReminders,
      reminderHour: hour,
      reminderMinute: minute,
      mealReminders: mealReminders,
      mealReminderHour: mealHour,
      mealReminderMinute: mealMinute,
      hydrationReminders: hydrationReminders,
      hydrationReminderHour: hydrationHour,
      hydrationReminderMinute: hydrationMinute,
      reminderDays: Set.unmodifiable(days),
    );
  }

  Future<void> saveNotifications(NotificationSettings settings) async {
    bool validTime(int hour, int minute) =>
        hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59;
    if (!validTime(settings.reminderHour, settings.reminderMinute) ||
        !validTime(settings.mealReminderHour, settings.mealReminderMinute) ||
        !validTime(
          settings.hydrationReminderHour,
          settings.hydrationReminderMinute,
        ) ||
        settings.reminderDays.any((day) => day < 1 || day > 7)) {
      throw ArgumentError('Unsupported reminder time.');
    }
    await _write(_notificationSettingsKey, {
      'workoutReminders': settings.workoutReminders,
      'reminderHour': settings.reminderHour,
      'reminderMinute': settings.reminderMinute,
      'mealReminders': settings.mealReminders,
      'mealReminderHour': settings.mealReminderHour,
      'mealReminderMinute': settings.mealReminderMinute,
      'hydrationReminders': settings.hydrationReminders,
      'hydrationReminderHour': settings.hydrationReminderHour,
      'hydrationReminderMinute': settings.hydrationReminderMinute,
      'reminderDays': settings.reminderDays.toList()..sort(),
    });
  }

  Future<PrivacySettings> loadPrivacy() async {
    final json = await _read(_privacySettingsKey);
    if (json == null) return const PrivacySettings();
    final privateProfile = json['privateProfile'];
    final shareActivity = json['shareWorkoutActivity'];
    if (privateProfile is! bool || shareActivity is! bool) {
      throw const FormatException(
        'Las preferencias de privacidad no son válidas.',
      );
    }
    return PrivacySettings(
      privateProfile: privateProfile,
      shareWorkoutActivity: shareActivity,
    );
  }

  Future<void> savePrivacy(PrivacySettings settings) =>
      _write(_privacySettingsKey, {
        'privateProfile': settings.privateProfile,
        'shareWorkoutActivity': settings.shareWorkoutActivity,
      });

  Future<Map<String, Object?>?> _read(String key) async {
    final value = await _storage.read(key);
    if (value == null) return null;
    if (value == 'null' || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map) throw const FormatException();
      return Map<String, Object?>.from(decoded);
    } on Object {
      throw const FormatException(
        'Las preferencias guardadas no se pueden leer.',
      );
    }
  }

  Future<void> _write(String key, Map<String, Object?> value) async {
    await _storage.write(key, jsonEncode(value));
    if (!_changes.isClosed) _changes.add(null);
  }
}
