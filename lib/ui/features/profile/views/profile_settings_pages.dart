import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/app_feedback.dart';

import '../../../../app/localization/device_time_format.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/section_heading.dart';
import '../models/profile_settings.dart';
import '../../../../app/localization/locale_controller.dart';
import '../../../../app/localization/localization_extensions.dart';

class AppLanguagePage extends StatelessWidget {
  const AppLanguagePage({super.key, required this.localeController});

  final LocaleController localeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.settingsLanguageTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.x6),
            children: [
              Text(
                context.l10n.settingsLanguageDescription,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.x4),
              RadioGroup<String?>(
                groupValue: localeController.locale?.languageCode,
                onChanged: (languageCode) =>
                    _saveLanguage(context, languageCode),
                child: Column(
                  children: [
                    RadioListTile<String?>(
                      value: null,
                      title: Text(context.l10n.settingsLanguageAutomatic),
                      subtitle: Text(
                        context.l10n.settingsLanguageSystemDescription,
                      ),
                    ),
                    RadioListTile<String?>(
                      value: 'es',
                      title: Text(context.l10n.settingsLanguageSpanish),
                    ),
                    RadioListTile<String?>(
                      value: 'en',
                      title: Text(context.l10n.settingsLanguageEnglish),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveLanguage(BuildContext context, String? languageCode) async {
    try {
      await localeController.setLanguageCode(languageCode);
    } on Object {
      if (!context.mounted) return;
      AppFeedback.error(context.l10n.profileSettingsSaveFailed);
    }
  }
}

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({
    super.key,
    required this.profile,
    required this.email,
    required this.googleName,
  });

  final ForzaProfile profile;
  final String email;
  final String? googleName;

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.profile.fullName,
  );
  late bool _useGoogleName = widget.profile.useGoogleName;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profileEditTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x6,
                  AppSpacing.x2,
                  AppSpacing.x6,
                  AppSpacing.x8,
                ),
                children: [
                  const SizedBox(height: AppSpacing.x4),
                  Text(
                    context.l10n.profileYourInformation,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    context.l10n.profileUpdateInformation,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.x6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: context.l10n.profileNameField,
                    ),
                    onChanged: (_) {
                      if (_useGoogleName) {
                        setState(() => _useGoogleName = false);
                      }
                    },
                    validator: (value) => value == null || value.trim().isEmpty
                        ? context.l10n.profileNameRequired
                        : value.trim().runes.length > 80
                        ? context.l10n.profileNameTooLong
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.formHelp),
                  Text(
                    context.l10n.profileNameLocalNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (widget.googleName?.trim().isNotEmpty == true) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() {
                          _useGoogleName = true;
                          _nameController.text = widget.googleName!.trim();
                        }),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(context.l10n.profileUseGoogleName),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x3),
                  TextFormField(
                    initialValue: widget.email,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.profileEmailField,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x6),
                  FilledButton.icon(
                    onPressed: _continueToConfirmation,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(context.l10n.profileReviewChanges),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _continueToConfirmation() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = ForzaProfile(
      fullName: _nameController.text.trim(),
      useGoogleName: _useGoogleName,
    );
    final confirmed = await Navigator.of(context).push<ForzaProfile>(
      MaterialPageRoute<ForzaProfile>(
        builder: (_) => ProfileReviewPage(profile: draft, email: widget.email),
      ),
    );
    if (!mounted || confirmed == null) return;
    Navigator.of(context).pop(confirmed);
  }
}

class AppAppearancePage extends StatefulWidget {
  const AppAppearancePage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.showNavigationLabels,
    required this.onShowNavigationLabelsChanged,
  });

  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeModeChanged;
  final bool showNavigationLabels;
  final Future<void> Function(bool) onShowNavigationLabelsChanged;

  @override
  State<AppAppearancePage> createState() => _AppAppearancePageState();
}

class _AppAppearancePageState extends State<AppAppearancePage> {
  late ThemeMode _themeMode = widget.themeMode;
  late bool _showNavigationLabels = widget.showNavigationLabels;
  bool _savingNavigationLabels = false;

  Future<void> _selectMode(ThemeMode mode) async {
    try {
      await widget.onThemeModeChanged(mode);
      if (mounted) setState(() => _themeMode = mode);
    } on Object {
      if (!mounted) return;
      AppFeedback.error(context.l10n.profileSettingsSaveFailed);
    }
  }

  Future<void> _setNavigationLabels(bool value) async {
    setState(() => _savingNavigationLabels = true);
    try {
      await widget.onShowNavigationLabelsChanged(value);
      if (mounted) setState(() => _showNavigationLabels = value);
    } on Object {
      if (!mounted) return;
      AppFeedback.error(context.l10n.profileSettingsSaveFailed);
    } finally {
      if (mounted) setState(() => _savingNavigationLabels = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsAppearanceTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6,
            AppSpacing.x2,
            AppSpacing.x6,
            AppSpacing.x8,
          ),
          children: [
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.settingsThemeTitle,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              context.l10n.settingsThemeDescription,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.x6),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: RadioGroup<ThemeMode>(
                groupValue: _themeMode,
                onChanged: (mode) {
                  if (mode != null) _selectMode(mode);
                },
                child: Column(
                  children: [
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.system,
                      title: Text(context.l10n.settingsThemeSystem),
                      subtitle: Text(
                        context.l10n.settingsThemeSystemDescription,
                      ),
                    ),
                    const Divider(height: 1, indent: 56),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.light,
                      title: Text(context.l10n.settingsThemeLight),
                    ),
                    const Divider(height: 1, indent: 56),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.dark,
                      title: Text(context.l10n.settingsThemeDark),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                value: _showNavigationLabels,
                onChanged: _savingNavigationLabels
                    ? null
                    : _setNavigationLabels,
                title: Text(context.l10n.profileShowNavigationLabels),
                subtitle: Text(context.l10n.profileShowNavigationLabelsHint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppPreferencesPage extends StatefulWidget {
  const AppPreferencesPage({super.key, required this.preferences});

  final AppPreferences preferences;

  @override
  State<AppPreferencesPage> createState() => _AppPreferencesPageState();
}

class AppPreferencesOptions extends StatefulWidget {
  const AppPreferencesOptions({
    super.key,
    required this.preferences,
    required this.onChanged,
  });

  final AppPreferences preferences;
  final ValueChanged<AppPreferences> onChanged;

  @override
  State<AppPreferencesOptions> createState() => _AppPreferencesOptionsState();
}

class _AppPreferencesOptionsState extends State<AppPreferencesOptions> {
  late String _weightUnit = widget.preferences.weightUnit;
  late String _weekStartsOn = widget.preferences.weekStartsOn;
  late bool _hapticsEnabled = widget.preferences.hapticsEnabled;

  void _notify() => widget.onChanged(
    AppPreferences(
      weightUnit: _weightUnit,
      weekStartsOn: _weekStartsOn,
      hapticsEnabled: _hapticsEnabled,
      showNavigationLabels: widget.preferences.showNavigationLabels,
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeading(title: context.l10n.profileWeightUnitTitle),
      Wrap(
        spacing: AppSpacing.x2,
        children: [
          for (final unit in ['kg', 'lb'])
            ChoiceChip(
              label: Text(
                unit == 'kg'
                    ? context.l10n.profileKilograms
                    : context.l10n.profilePounds,
              ),
              selected: unit == _weightUnit,
              selectedColor: context.appColors.surfaceMuted,
              onSelected: (_) => setState(() {
                _weightUnit = unit;
                _notify();
              }),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.x6),
      SectionHeading(title: context.l10n.profileWeekStartTitle),
      Wrap(
        spacing: AppSpacing.x2,
        children: [
          for (final day in ['Lunes', 'Domingo'])
            ChoiceChip(
              label: Text(
                day == 'Lunes'
                    ? context.l10n.profileWeekMonday
                    : context.l10n.profileWeekSunday,
              ),
              selected: day == _weekStartsOn,
              selectedColor: context.appColors.surfaceMuted,
              onSelected: (_) => setState(() {
                _weekStartsOn = day;
                _notify();
              }),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.x6),
      AppSurfaceCard(
        padding: EdgeInsets.zero,
        child: SwitchListTile(
          title: Text(context.l10n.profileHapticTitle),
          subtitle: Text(context.l10n.profileHapticDescription),
          value: _hapticsEnabled,
          onChanged: (value) => setState(() {
            _hapticsEnabled = value;
            _notify();
          }),
        ),
      ),
    ],
  );
}

class _AppPreferencesPageState extends State<AppPreferencesPage> {
  late String _weightUnit = widget.preferences.weightUnit;
  late String _weekStartsOn = widget.preferences.weekStartsOn;
  late bool _hapticsEnabled = widget.preferences.hapticsEnabled;
  late bool _showNavigationLabels = widget.preferences.showNavigationLabels;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profilePreferencesTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6,
            AppSpacing.x2,
            AppSpacing.x6,
            AppSpacing.x8,
          ),
          children: [
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.profileTailoredTitle,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              context.l10n.profileTailoredDescription,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.x8),
            AppPreferencesOptions(
              preferences: widget.preferences,
              onChanged: (preferences) => setState(() {
                _weightUnit = preferences.weightUnit;
                _weekStartsOn = preferences.weekStartsOn;
                _hapticsEnabled = preferences.hapticsEnabled;
                _showNavigationLabels = preferences.showNavigationLabels;
              }),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _SaveBar(
        label: context.l10n.profileSavePreferences,
        onPressed: () => Navigator.of(context).pop(
          AppPreferences(
            weightUnit: _weightUnit,
            weekStartsOn: _weekStartsOn,
            hapticsEnabled: _hapticsEnabled,
            showNavigationLabels: _showNavigationLabels,
          ),
        ),
      ),
    );
  }
}

class NotificationsSettingsPage extends StatefulWidget {
  const NotificationsSettingsPage({super.key, required this.settings});

  final NotificationSettings settings;

  @override
  State<NotificationsSettingsPage> createState() =>
      _NotificationsSettingsPageState();
}

class _NotificationsSettingsPageState extends State<NotificationsSettingsPage> {
  late bool _workoutReminders = widget.settings.workoutReminders;
  late TimeOfDay _reminderTime = TimeOfDay(
    hour: widget.settings.reminderHour,
    minute: widget.settings.reminderMinute,
  );
  late bool _mealReminders = widget.settings.mealReminders;
  late TimeOfDay _mealReminderTime = TimeOfDay(
    hour: widget.settings.mealReminderHour,
    minute: widget.settings.mealReminderMinute,
  );
  late bool _hydrationReminders = widget.settings.hydrationReminders;
  late TimeOfDay _hydrationReminderTime = TimeOfDay(
    hour: widget.settings.hydrationReminderHour,
    minute: widget.settings.hydrationReminderMinute,
  );
  late final Set<int> _reminderDays = {...widget.settings.reminderDays};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profileNotificationsPageTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6,
            AppSpacing.x2,
            AppSpacing.x6,
            AppSpacing.x8,
          ),
          children: [
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.profileNotificationsHeading,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              context.l10n.profileNotificationsDescription,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.x6),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(context.l10n.profileWorkoutReminders),
                    subtitle: Text(context.l10n.profileReminderDescription),
                    value: _workoutReminders,
                    onChanged: (value) =>
                        setState(() => _workoutReminders = value),
                  ),
                  if (_workoutReminders) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.schedule_rounded),
                      title: Text(context.l10n.profileReminderTime),
                      trailing: Text(
                        formatDeviceTimeOfDay(context, _reminderTime),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      onTap: _pickReminderTime,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.profileNutritionReminders,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              context.l10n.profileNutritionRemindersDescription,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.x3),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(context.l10n.profileMealReminders),
                    subtitle: Text(context.l10n.profileNutritionReminderNotice),
                    value: _mealReminders,
                    onChanged: (value) =>
                        setState(() => _mealReminders = value),
                  ),
                  if (_mealReminders) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.restaurant_outlined),
                      title: Text(context.l10n.profileReminderTime),
                      trailing: Text(
                        formatDeviceTimeOfDay(context, _mealReminderTime),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      onTap: () => _pickNutritionReminderTime(
                        _mealReminderTime,
                        (value) => _mealReminderTime = value,
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(context.l10n.profileHydrationReminders),
                    subtitle: Text(context.l10n.profileNutritionReminderNotice),
                    value: _hydrationReminders,
                    onChanged: (value) =>
                        setState(() => _hydrationReminders = value),
                  ),
                  if (_hydrationReminders) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.water_drop_outlined),
                      title: Text(context.l10n.profileReminderTime),
                      trailing: Text(
                        formatDeviceTimeOfDay(context, _hydrationReminderTime),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      onTap: () => _pickNutritionReminderTime(
                        _hydrationReminderTime,
                        (value) => _hydrationReminderTime = value,
                      ),
                    ),
                  ],
                  if (_mealReminders || _hydrationReminders) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.l10n.profileReminderDays),
                          const SizedBox(height: AppSpacing.x2),
                          Wrap(
                            spacing: AppSpacing.x1,
                            runSpacing: AppSpacing.x1,
                            children: [
                              for (var day = 1; day <= 7; day++)
                                FilterChip(
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  label: Text(
                                    MaterialLocalizations.of(context)
                                        .narrowWeekdays[day % 7],
                                  ),
                                  selected: _reminderDays.contains(day),
                                  onSelected: (selected) {
                                    setState(() {
                                      if (selected) {
                                        _reminderDays.add(day);
                                      } else {
                                        _reminderDays.remove(day);
                                      }
                                    });
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _SaveBar(
        label: context.l10n.profileSavePreferences,
        onPressed: () => Navigator.of(context).pop(
          NotificationSettings(
            workoutReminders: _workoutReminders,
            reminderHour: _reminderTime.hour,
            reminderMinute: _reminderTime.minute,
            mealReminders: _mealReminders,
            mealReminderHour: _mealReminderTime.hour,
            mealReminderMinute: _mealReminderTime.minute,
            hydrationReminders: _hydrationReminders,
            hydrationReminderHour: _hydrationReminderTime.hour,
            hydrationReminderMinute: _hydrationReminderTime.minute,
            reminderDays: Set.unmodifiable(_reminderDays),
          ),
        ),
      ),
    );
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null) setState(() => _reminderTime = picked);
  }

  Future<void> _pickNutritionReminderTime(
    TimeOfDay current,
    ValueChanged<TimeOfDay> onPicked,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked != null) setState(() => onPicked(picked));
  }
}

class PrivacyAccountPage extends StatefulWidget {
  const PrivacyAccountPage({super.key, required this.settings});

  final PrivacySettings settings;

  @override
  State<PrivacyAccountPage> createState() => _PrivacyAccountPageState();
}

class _PrivacyAccountPageState extends State<PrivacyAccountPage> {
  late bool _privateProfile = widget.settings.privateProfile;
  late bool _shareActivity = widget.settings.shareWorkoutActivity;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profilePrivacyPageTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6,
            AppSpacing.x2,
            AppSpacing.x6,
            AppSpacing.x8,
          ),
          children: [
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.profilePrivacyHeading,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              context.l10n.profilePrivacyDescription,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.x6),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(context.l10n.profilePrivateTitle),
                    subtitle: Text(context.l10n.profilePrivateDescription),
                    value: _privateProfile,
                    onChanged: (value) =>
                        setState(() => _privateProfile = value),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(context.l10n.profileShareActivityTitle),
                    subtitle: Text(
                      context.l10n.profileShareActivityDescription,
                    ),
                    value: _shareActivity,
                    onChanged: (value) =>
                        setState(() => _shareActivity = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _SaveBar(
        label: context.l10n.profileSavePrivacy,
        onPressed: () => Navigator.of(context).pop(
          PrivacySettings(
            privateProfile: _privateProfile,
            shareWorkoutActivity: _shareActivity,
          ),
        ),
      ),
    );
  }
}

class ProfileReviewPage extends StatelessWidget {
  const ProfileReviewPage({
    super.key,
    required this.profile,
    required this.email,
  });

  final ForzaProfile profile;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profileReviewTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.x6),
              children: [
                const SizedBox(height: AppSpacing.x8),
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.appColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 34,
                    color: context.appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.x6),
                Text(
                  context.l10n.profileConfirmHeading,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  context.l10n.profileConfirmDescription,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.x6),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AccountValue(
                        label: context.l10n.profileName,
                        value: profile.fullName,
                      ),
                      const Divider(height: AppSpacing.x6),
                      _AccountValue(
                        label: context.l10n.profileEmailField,
                        value: email,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x6),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(profile),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(context.l10n.profileSaveDetails),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountValue extends StatelessWidget {
  const _AccountValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.x1),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x6,
          AppSpacing.x3,
          AppSpacing.x6,
          AppSpacing.x4,
        ),
        child: FilledButton(onPressed: onPressed, child: Text(label)),
      ),
    );
  }
}
