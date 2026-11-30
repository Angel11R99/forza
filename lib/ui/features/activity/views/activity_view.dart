import 'dart:convert';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/forza_brand.dart';
import '../../../core/widgets/section_heading.dart';
import '../../onboarding/views/training_session_flow.dart';
import '../../profile/models/profile_settings.dart';
import '../../../../domain/use_cases/training_plan_builder.dart';
import '../../../../domain/models/workout_record.dart';
import '../../../../data/repositories/workout_log_repository.dart';
import '../../../../data/repositories/training_schedule_repository.dart';
import '../../../../domain/models/scheduled_training_session.dart';
import '../../../../app/localization/localization_extensions.dart';
import '../../../core/feedback/app_feedback.dart';
import 'reschedule_session_page.dart';

class ActivityView extends StatefulWidget {
  const ActivityView({
    super.key,
    required this.settings,
    required this.records,
    required this.onWorkoutCompleted,
    required this.onSessionClosed,
    required this.workoutLogRepository,
    required this.scheduledSessions,
    required this.onRescheduleSession,
    required this.onSessionStarted,
    required this.onSkipSession,
    required this.onUndoSkipSession,
    this.preferences = const AppPreferences(),
  });

  final TrainingSettings settings;
  final List<WorkoutRecord> records;
  final Future<void> Function(WorkoutRecord) onWorkoutCompleted;
  final Future<void> Function() onSessionClosed;
  final WorkoutLogRepository workoutLogRepository;
  final List<ScheduledTrainingSession> scheduledSessions;
  final Future<bool> Function(DateTime, DateTime) onRescheduleSession;
  final Future<bool> Function(DateTime) onSessionStarted;
  final Future<bool> Function(DateTime) onSkipSession;
  final Future<bool> Function(DateTime) onUndoSkipSession;
  final AppPreferences preferences;

  @override
  State<ActivityView> createState() => _ActivityViewState();
}

class _ActivityViewState extends State<ActivityView> {
  static const _planBuilder = TrainingPlanBuilder();
  late DateTime _selectedDate;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _selectedDate = _dateOnly(today);
    _visibleMonth = DateTime(today.year, today.month);
  }

  void _moveMonth(int offset) {
    final nextMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + offset,
    );
    _focusMonth(nextMonth);
  }

  void _focusMonth(DateTime month) {
    final nextMonth = DateTime(month.year, month.month);
    final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;

    setState(() {
      _visibleMonth = nextMonth;
      _selectedDate = DateTime(
        nextMonth.year,
        nextMonth.month,
        _selectedDate.day.clamp(1, lastDay).toInt(),
      );
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = _dateOnly(date);
      _visibleMonth = DateTime(date.year, date.month);
    });
  }

  Future<void> _reschedule() async {
    final source = _dateOnly(_selectedDate);
    final session = _sessionForDate(source);
    if (session == null) return;
    final options = _availableDatesAfter(source);
    final target = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute<DateTime>(
        builder: (_) => RescheduleSessionPage(
          sessionDate: source,
          sessionTitle: _localizedSessionTitle(context, session.title),
          sessionIcon: session.icon,
          availableDates: options,
        ),
      ),
    );
    if (!mounted || target == null) return;

    final moved = await widget.onRescheduleSession(source, target);
    if (!mounted) return;
    if (!moved) {
      AppFeedback.warning(
        context.l10n.activityRescheduleConflict,
        deduplicationKey: 'activity-reschedule-conflict',
      );
      return;
    }
    setState(() {
      _selectedDate = target;
      _visibleMonth = DateTime(target.year, target.month);
    });

    AppFeedback.success(
      context.l10n.activityRescheduled(
        _formatDate(target, Localizations.localeOf(context).toLanguageTag()),
      ),
    );
  }

  Future<void> _startSession() async {
    final planned = _scheduledForDate(_selectedDate);
    final started = await widget.onSessionStarted(_selectedDate);
    if (!mounted || !started) return;
    final record = await Navigator.of(context).push<WorkoutRecord>(
      MaterialPageRoute<WorkoutRecord>(
        builder: (_) => TrainingSessionFlow(
          settings: widget.settings,
          workoutLogRepository: widget.workoutLogRepository,
          sessionIndex:
              planned?.sessionIndex ?? _sessionIndexForDate(_selectedDate),
          scheduledDate: _selectedDate,
          plannedSession: planned?.plannedSession,
          planVersion: planned?.planVersion ?? 1,
          weightUnit: widget.preferences.weightUnit,
        ),
      ),
    );
    if (!mounted) return;
    await widget.onSessionClosed();
    if (record == null || !mounted) return;
    await widget.onWorkoutCompleted(record);
  }

  Future<void> _markSessionCompleted() async {
    final session = _sessionForDate(_selectedDate);
    if (session == null) return;
    final confirmed = await _confirmAction(
      context.l10n.activityConfirmExternalTitle,
      context.l10n.activityConfirmExternalMessage,
    );
    if (!mounted || !confirmed) return;
    final scheduled = _scheduledForDate(_selectedDate);
    final planned = scheduled?.plannedSession;
    await widget.onWorkoutCompleted(
      WorkoutRecord(
        scheduledDate: _selectedDate,
        completedAt: DateTime.now(),
        title: session.title,
        goal: widget.settings.goal,
        durationMinutes: widget.settings.sessionMinutes,
        exerciseCount: session.exerciseCount,
        exercises: [
          for (final exercise in planned?.exercises ?? const []) exercise.name,
        ],
        exerciseIds: [
          for (final exercise in planned?.exercises ?? const [])
            exercise.catalogId,
        ],
        exercisePositions: [
          for (var index = 0; index < (planned?.exercises.length ?? 0); index++)
            index,
        ],
        planVersion: scheduled?.planVersion ?? 1,
        planSnapshot: scheduled?.planSnapshot ?? '',
        completedOutsideApp: true,
      ),
    );
  }

  Future<void> _skipSession() async {
    final confirmed = await _confirmAction(
      context.l10n.activityConfirmSkipTitle,
      context.l10n.activityConfirmSkipMessage,
    );
    if (!mounted || !confirmed) return;
    final skipped = await widget.onSkipSession(_dateOnly(_selectedDate));
    if (!mounted || !skipped) return;
    AppFeedback.info(
      context.l10n.activitySessionSkipped,
      deduplicationKey: 'activity-session-skipped',
    );
  }

  Future<bool> _confirmAction(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.l10n.activityConfirmAction),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _undoSkipSession() async {
    final restored = await widget.onUndoSkipSession(_dateOnly(_selectedDate));
    if (!mounted || !restored) return;
    AppFeedback.success(
      context.l10n.activitySkipUndone,
      deduplicationKey: 'activity-skip-undone',
    );
  }

  @override
  Widget build(BuildContext context) {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final session = _sessionForDate(_selectedDate);
    final completedRecord = widget.records
        .where((record) => _isSameDay(record.date, _selectedDate))
        .firstOrNull;
    final horizontalPadding = AppSpacing.pageGutter(
      MediaQuery.sizeOf(context).width,
    );

    return CustomScrollView(
      key: const PageStorageKey<String>('activity-scroll'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSpacing.x6,
            horizontalPadding,
            AppSpacing.x8,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ForzaEyebrow(
                  label: DateFormat(
                    'EEEE, d MMMM',
                    localeName,
                  ).format(DateTime.now()),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  context.l10n.activityTitle,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  context.l10n.activitySubtitle,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.x8),
                AppSurfaceCard(
                  expand: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x4,
                    AppSpacing.x2,
                    AppSpacing.x4,
                    AppSpacing.x4,
                  ),
                  child: Column(
                    children: [
                      _MonthHeader(
                        month: _visibleMonth,
                        localeName: localeName,
                        onPrevious: () => _moveMonth(-1),
                        onNext: () => _moveMonth(1),
                        onToday: () => _selectDate(DateTime.now()),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final textScale = MediaQuery.textScalerOf(context)
                              .scale(1);
                          final desiredRowHeight =
                              44 + (textScale - 1).clamp(0, 1) * 16;
                          final rowHeight = math
                              .min(desiredRowHeight, constraints.maxWidth / 7)
                              .clamp(44.0, 60.0)
                              .toDouble();

                          return TableCalendar<_CalendarDayStatus>(
                            key: const ValueKey('activity-calendar'),
                            firstDay: DateTime(2000, 1, 1),
                            lastDay: DateTime(2100, 12, 31),
                            focusedDay: _visibleMonth,
                            locale: localeName,
                            startingDayOfWeek:
                                widget.preferences.weekStartsOn == 'Domingo'
                                ? StartingDayOfWeek.sunday
                                : StartingDayOfWeek.monday,
                            calendarFormat: CalendarFormat.month,
                            headerVisible: false,
                            daysOfWeekHeight: 24 * textScale,
                            rowHeight: rowHeight,
                            sixWeekMonthsEnforced: true,
                            selectedDayPredicate: (day) =>
                                _isSameDay(day, _selectedDate),
                            eventLoader: (day) {
                              final status = _calendarStatusForDate(day);
                              return status == null ? const [] : [status];
                            },
                            calendarBuilders: CalendarBuilders<_CalendarDayStatus>(
                              markerBuilder: (context, day, events) {
                                if (events.isEmpty) return null;
                                final status = events.first;
                                return Positioned(
                                  bottom: 1,
                                  child: Semantics(
                                    label:
                                        '${DateFormat.yMMMMd(localeName).format(day)} · ${_calendarStatusLabel(context, status)}',
                                    child: Icon(
                                      status.icon,
                                      size: 14,
                                      color: context.appColors.accent,
                                    ),
                                  ),
                                );
                              },
                            ),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDate = _dateOnly(selectedDay);
                                _visibleMonth = DateTime(
                                  focusedDay.year,
                                  focusedDay.month,
                                );
                              });
                            },
                            onPageChanged: (focusedDay) {
                              _focusMonth(focusedDay);
                            },
                            daysOfWeekStyle: DaysOfWeekStyle(
                              weekdayStyle: Theme.of(context)
                                  .textTheme
                                  .labelLarge!
                                  .copyWith(
                                    color: context.appColors.textSecondary,
                                  ),
                              weekendStyle: Theme.of(context)
                                  .textTheme
                                  .labelLarge!
                                  .copyWith(
                                    color: context.appColors.textSecondary,
                                  ),
                              dowTextFormatter: (date, locale) =>
                                  DateFormat.E(locale)
                                      .format(date)
                                      .substring(0, 1)
                                      .toUpperCase(),
                            ),
                            calendarStyle: CalendarStyle(
                              outsideDaysVisible: false,
                              cellMargin: const EdgeInsets.all(2),
                              markerSize: 4,
                              markersAnchor: 0.78,
                              markerDecoration: BoxDecoration(
                                color: context.appColors.accent,
                                shape: BoxShape.circle,
                              ),
                              defaultTextStyle: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!,
                              weekendTextStyle: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!,
                              todayTextStyle: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!
                                  .copyWith(
                                    color: context.appColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                              todayDecoration: BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              selectedTextStyle: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!
                                  .copyWith(
                                    color: context.appColors.inverseText,
                                    fontWeight: FontWeight.w600,
                                  ),
                              selectedDecoration: BoxDecoration(
                                color: context.appColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      const _CalendarLegend(),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x8),
                SectionHeading(title: context.l10n.activityTodayDetail),
                _DayDetailCard(
                  date: _selectedDate,
                  localeName: localeName,
                  session: session,
                  completedRecord: completedRecord,
                  plannedExercises: _plannedExercisesForDate(_selectedDate),
                  isCompleted: widget.records.any(
                    (record) => _isSameDay(record.date, _selectedDate),
                  ),
                  isInProgress:
                      _scheduledForDate(_selectedDate)?.isInProgress ?? false,
                  isSkipped:
                      _scheduledForDate(_selectedDate)?.isSkipped ?? false,
                  canComplete: !_dateOnly(_selectedDate)
                      .isAfter(_dateOnly(DateTime.now())),
                  onReschedule: _reschedule,
                  onStart: _startSession,
                  onMarkCompleted: _markSessionCompleted,
                  onSkip: _skipSession,
                  onUndoSkip: _undoSkipSession,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  _TrainingSession? _sessionForDate(DateTime date) {
    final normalizedDate = _dateOnly(date);
    final persisted = _scheduledForDate(normalizedDate);
    if (persisted != null) {
      return _TrainingSession(
        title: _localizedSessionTitle(context, persisted.title),
        detail: _localizedSessionFocus(context, persisted.focus),
        duration: '${persisted.durationMinutes} min',
        exerciseCount: persisted.exerciseCount,
        icon: switch (persisted.sessionIndex % 3) {
          0 => Icons.fitness_center_rounded,
          1 => Icons.directions_run_rounded,
          _ => Icons.bolt_rounded,
        },
      );
    }
    final record = widget.records
        .where((item) => _isSameDay(item.date, normalizedDate))
        .firstOrNull;
    if (record != null) {
      return _TrainingSession(
        title: record.title,
        detail: record.goal,
        duration: '${record.durationMinutes} min',
        exerciseCount: record.exerciseCount,
        icon: Icons.check_circle_outline_rounded,
      );
    }
    if (widget.scheduledSessions.any(
      (item) =>
          item.originalDate != null &&
          _isSameDay(item.originalDate!, normalizedDate),
    )) {
      return null;
    }

    // The weekly plan only supplies a fallback while the persisted agenda is
    // authoritative: infer missing upcoming entries inside its horizon, never
    // historical sessions or dates the user cannot have scheduled yet.
    final today = _dateOnly(DateTime.now());
    final lastSchedulableDate = today.add(
      const Duration(days: TrainingScheduleRepository.defaultDaysAhead),
    );
    if (normalizedDate.isBefore(today) ||
        normalizedDate.isAfter(lastSchedulableDate)) {
      return null;
    }

    final plannedSessions = _planBuilder
        .buildWeek(
          trainingDays: widget.settings.trainingDays,
          sessionMinutes: widget.settings.sessionMinutes,
          goal: widget.settings.goal,
          experience: widget.settings.experience,
          equipment: widget.settings.equipment,
          avoidedExerciseIds: widget.settings.avoidedExerciseIds,
        )
        .where((session) => session.weekday == date.weekday)
        .toList(growable: false);
    final plannedSession = plannedSessions.isEmpty
        ? null
        : plannedSessions.first;
    if (plannedSession == null) return null;

    return _TrainingSession(
      title: _localizedSessionTitle(context, plannedSession.title),
      detail: _localizedSessionFocus(context, plannedSession.focus),
      duration: '${plannedSession.durationMinutes} min',
      exerciseCount: plannedSession.exercises.length,
      icon: switch (date.weekday % 3) {
        0 => Icons.fitness_center_rounded,
        1 => Icons.directions_run_rounded,
        _ => Icons.bolt_rounded,
      },
    );
  }

  List<PlannedExercise> _plannedExercisesForDate(DateTime date) {
    final record = widget.records
        .where((item) => _isSameDay(item.date, date))
        .firstOrNull;
    if (record != null && record.planSnapshot.isNotEmpty) {
      try {
        final decoded = jsonDecode(record.planSnapshot);
        if (decoded is Map) {
          return PlannedTrainingSession.fromJson(
            Map<String, Object?>.from(decoded),
          ).exercises;
        }
      } on Object {
        // Fall back to the saved schedule or the current plan for legacy data.
      }
    }
    final saved = _scheduledForDate(date)?.plannedSession;
    if (saved != null) return saved.exercises;
    // A legacy workout without a saved plan snapshot still has real recorded
    // exercises, but the current plan cannot safely stand in for its old plan.
    if (record != null) return const [];
    return _planBuilder
            .buildWeek(
              trainingDays: widget.settings.trainingDays,
              sessionMinutes: widget.settings.sessionMinutes,
              goal: widget.settings.goal,
              experience: widget.settings.experience,
              equipment: widget.settings.equipment,
              avoidedExerciseIds: widget.settings.avoidedExerciseIds,
            )
            .where((session) => session.weekday == date.weekday)
            .firstOrNull
            ?.exercises ??
        const [];
  }

  _CalendarDayStatus? _calendarStatusForDate(DateTime date) {
    final completed =
        widget.records.any((record) => _isSameDay(record.date, date)) ||
        _scheduledForDate(date)?.isCompleted == true;
    if (completed) return _CalendarDayStatus.completed;
    final scheduled = _scheduledForDate(date);
    if (scheduled?.isSkipped == true) return _CalendarDayStatus.skipped;
    if (scheduled?.isInProgress == true) {
      return _CalendarDayStatus.inProgress;
    }
    if (scheduled != null || _sessionForDate(date) != null) {
      return _CalendarDayStatus.pending;
    }
    if (widget.scheduledSessions.any(
      (item) =>
          item.originalDate != null &&
          _isSameDay(item.originalDate!, date) &&
          !_isSameDay(item.scheduledDate, date),
    )) {
      return _CalendarDayStatus.rescheduled;
    }
    return null;
  }

  ScheduledTrainingSession? _scheduledForDate(DateTime date) {
    for (final session in widget.scheduledSessions) {
      if (_isSameDay(session.scheduledDate, date)) return session;
    }
    return null;
  }

  int _sessionIndexForDate(DateTime date) {
    final days = widget.settings.trainingDays.toList()..sort();
    final index = days.indexOf(date.weekday);
    return index < 0 ? 0 : index;
  }

  List<DateTime> _availableDatesAfter(DateTime date) {
    final dates = <DateTime>[];
    for (var offset = 1; offset <= 14 && dates.length < 4; offset++) {
      final candidate = DateTime(date.year, date.month, date.day + offset);
      if (_sessionForDate(candidate) == null) dates.add(candidate);
    }
    return dates;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

enum _CalendarDayStatus {
  pending(Icons.circle_outlined),
  completed(Icons.check_circle_rounded),
  skipped(Icons.cancel_outlined),
  inProgress(Icons.play_circle_outline_rounded),
  rescheduled(Icons.event_repeat_rounded);

  const _CalendarDayStatus(this.icon);
  final IconData icon;
}

String _calendarStatusLabel(BuildContext context, _CalendarDayStatus status) =>
    switch (status) {
      _CalendarDayStatus.pending => context.l10n.homeStatusPending,
      _CalendarDayStatus.completed => context.l10n.activitySessionCompleted,
      _CalendarDayStatus.skipped => context.l10n.activitySessionSkipped,
      _CalendarDayStatus.inProgress => context.l10n.activityWorkoutInProgress,
      _CalendarDayStatus.rescheduled => context.l10n.activityStatusRescheduled,
    };

String _calendarLegendLabel(BuildContext context, _CalendarDayStatus status) =>
    switch (status) {
      _CalendarDayStatus.pending => context.l10n.homeStatusPending,
      _CalendarDayStatus.completed => context.l10n.homeStatusCompleted,
      _CalendarDayStatus.skipped => context.l10n.homeStatusSkipped,
      _CalendarDayStatus.inProgress => context.l10n.activityStatusInProgress,
      _CalendarDayStatus.rescheduled => context.l10n.homeStatusRescheduled,
    };

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      key: const ValueKey('calendar-legend-button'),
      onPressed: () => _showLegend(context),
      icon: const Icon(Icons.info_outline_rounded, size: 18),
      label: Text(context.l10n.activityCalendarLegendAction),
    ),
  );

  Future<void> _showLegend(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x6,
          AppSpacing.x2,
          AppSpacing.x6,
          AppSpacing.x6,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.activityCalendarLegendTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.activityCalendarLegendClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                for (final status in _CalendarDayStatus.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.x2,
                    ),
                    child: Semantics(
                      label: _calendarStatusLabel(context, status),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Icon(
                              status.icon,
                              size: 18,
                              color: context.appColors.accent,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Expanded(
                            child: Text(
                              _calendarLegendLabel(context, status),
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.localeName,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final String localeName;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: context.l10n.activityPreviousMonth,
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            DateFormat.yMMMM(localeName).format(month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: context.l10n.activityToday,
          onPressed: onToday,
          icon: const Icon(Icons.today_rounded),
        ),
        IconButton(
          tooltip: context.l10n.activityNextMonth,
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _DayDetailCard extends StatelessWidget {
  const _DayDetailCard({
    required this.date,
    required this.localeName,
    required this.session,
    required this.completedRecord,
    required this.plannedExercises,
    required this.isCompleted,
    required this.isInProgress,
    required this.isSkipped,
    required this.canComplete,
    required this.onReschedule,
    required this.onStart,
    required this.onMarkCompleted,
    required this.onSkip,
    required this.onUndoSkip,
  });

  final DateTime date;
  final String localeName;
  final _TrainingSession? session;
  final WorkoutRecord? completedRecord;
  final List<PlannedExercise> plannedExercises;
  final bool isCompleted;
  final bool isInProgress;
  final bool isSkipped;
  final bool canComplete;
  final VoidCallback onReschedule;
  final VoidCallback onStart;
  final VoidCallback onMarkCompleted;
  final VoidCallback onSkip;
  final VoidCallback onUndoSkip;

  @override
  Widget build(BuildContext context) {
    final dateLabel = _formatDate(date, localeName);

    if (session == null) {
      return AppSurfaceCard(
        expand: true,
        padding: const EdgeInsets.all(AppSpacing.x6),
        child: Row(
          children: [
            const _SessionIcon(icon: Icons.self_improvement_rounded),
            const SizedBox(width: AppSpacing.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateLabel,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    context.l10n.activityRecoveryDay,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    context.l10n.activityNoSession,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AppSurfaceCard(
      expand: true,
      padding: const EdgeInsets.all(AppSpacing.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SessionIcon(icon: session!.icon),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateLabel,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      session!.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      session!.detail,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.x4),
          Wrap(
            spacing: AppSpacing.x6,
            runSpacing: AppSpacing.x2,
            children: [
              _SessionMetric(
                icon: Icons.schedule_rounded,
                label: session!.duration,
              ),
              _SessionMetric(
                icon: Icons.fitness_center_rounded,
                label: context.l10n.activityExerciseCount(
                  session!.exerciseCount,
                ),
              ),
            ],
          ),
          if (plannedExercises.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.activityPlannedRoutine,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.x1),
            for (final exercise in plannedExercises)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.fitness_center_rounded, size: 16),
                    const SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Text(
                        '${exercise.name} · ${exercise.prescription}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (isCompleted) ...[
            const SizedBox(height: AppSpacing.x4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: context.appColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, size: 19),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(child: Text(context.l10n.activitySessionCompleted)),
                ],
              ),
            ),
          ],
          if (isCompleted && completedRecord != null) ...[
            const SizedBox(height: AppSpacing.x4),
            Text(
              context.l10n.activityActualRecord,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              '${completedRecord!.durationMinutes} min · ${context.l10n.activityExerciseCount(completedRecord!.exerciseCount)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            for (final exercise in completedRecord!.exercises)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
                child: Text(
                  exercise,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            if (completedRecord!.completedOutsideApp ||
                completedRecord!.setResults.isEmpty) ...[
              const SizedBox(height: AppSpacing.x1),
              Text(
                context.l10n.activityOutsideAppDataNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.x1),
              Text(
                context.l10n.activitySetCount(
                  completedRecord!.setResults.length,
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
          if (isInProgress) ...[
            const SizedBox(height: AppSpacing.x4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: context.appColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Row(
                children: [
                  const Icon(Icons.play_circle_outline_rounded, size: 19),
                  const SizedBox(width: AppSpacing.x2),
                  Text(context.l10n.activityWorkoutInProgress),
                ],
              ),
            ),
          ],
          if (isSkipped) ...[
            const SizedBox(height: AppSpacing.x4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: context.appColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Row(
                children: [
                  const Icon(Icons.remove_circle_outline_rounded, size: 19),
                  const SizedBox(width: AppSpacing.x2),
                  Text(context.l10n.activitySessionSkipped),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onUndoSkip,
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: Text(context.l10n.activityUndoSkip),
              ),
            ),
          ] else if (!isCompleted) ...[
            const SizedBox(height: AppSpacing.x3),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: canComplete ? onStart : null,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  canComplete
                      ? isInProgress
                            ? context.l10n.activityContinueWorkout
                            : context.l10n.activityStartSession
                      : context.l10n.activityScheduledSession,
                ),
              ),
            ),
          ],
          if (!isCompleted && !isInProgress && !isSkipped) ...[
            const SizedBox(height: AppSpacing.x2),
            Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<_SessionAction>(
                tooltip: context.l10n.activityMoreActions,
                onSelected: (action) {
                  switch (action) {
                    case _SessionAction.completeOutside:
                      onMarkCompleted();
                    case _SessionAction.skip:
                      onSkip();
                    case _SessionAction.reschedule:
                      onReschedule();
                  }
                },
                itemBuilder: (context) => [
                  if (canComplete)
                    PopupMenuItem(
                      value: _SessionAction.completeOutside,
                      child: Text(context.l10n.activityCompletedOutside),
                    ),
                  PopupMenuItem(
                    value: _SessionAction.skip,
                    child: Text(context.l10n.activitySkipSession),
                  ),
                  PopupMenuItem(
                    value: _SessionAction.reschedule,
                    child: Text(context.l10n.activityChangeDay),
                  ),
                ],
                child: TextButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.more_horiz_rounded, size: 18),
                  label: Text(context.l10n.activityMoreActions),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SessionMetric extends StatelessWidget {
  const _SessionMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: AppSpacing.x2),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );
}

class _SessionIcon extends StatelessWidget {
  const _SessionIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: Icon(icon, size: 22, color: context.appColors.accent),
      ),
    );
  }
}

class _TrainingSession {
  const _TrainingSession({
    required this.title,
    required this.detail,
    required this.duration,
    required this.exerciseCount,
    required this.icon,
  });

  final String title;
  final String detail;
  final String duration;
  final int exerciseCount;
  final IconData icon;
}

enum _SessionAction { completeOutside, skip, reschedule }

String _formatDate(DateTime date, String localeName) =>
    DateFormat('EEEE, d MMMM', localeName).format(date);

String _localizedSessionTitle(BuildContext context, String title) =>
    switch (title) {
      'Tren superior' => context.l10n.onboardingUpperBody,
      'Tren inferior' => context.l10n.onboardingLowerBody,
      'Cuerpo completo' => context.l10n.onboardingFullBody,
      'Fuerza total' => context.l10n.progressTotalStrength,
      'Piernas y core' => context.l10n.progressLegsCore,
      _ => title,
    };

String _localizedSessionFocus(BuildContext context, String focus) =>
    switch (focus) {
      'Pecho, espalda y hombros' => context.l10n.activityFocusUpper,
      'Piernas y core' => context.l10n.activityFocusLower,
      'Rutina de cuerpo completo' => context.l10n.activityFocusFull,
      'Sin ejercicios compatibles' =>
        context.l10n.onboardingEmptySessionConflict,
      _ =>
        focus
            .split(', ')
            .map(
              (group) => switch (group) {
                'Pecho' => context.l10n.exerciseGroupChest,
                'Espalda' => context.l10n.exerciseGroupBack,
                'Hombros' => context.l10n.exerciseGroupShoulders,
                'Piernas' || 'Glúteos' => context.l10n.exerciseGroupLegs,
                'Core' => context.l10n.exerciseGroupCore,
                _ => group,
              },
            )
            .toSet()
            .join(', '),
    };
