import 'package:material_ui/material_ui.dart';

/// Semantic urgency for short, non-critical in-app feedback.
enum AppFeedbackSeverity { success, info, warning, error }

/// Optional action attached to a feedback message.
class AppFeedbackAction {
  const AppFeedbackAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// App-wide entry point for transient feedback.
///
/// Callers provide already localized copy from the UI layer. Domain and data
/// code should return typed results and must not depend on this presentation
/// API. A [deduplicationKey] suppresses identical events for a short window.
abstract final class AppFeedback {
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();
  static final Map<String, DateTime> _recentKeys = {};

  static void show(
    String message, {
    AppFeedbackSeverity severity = AppFeedbackSeverity.info,
    AppFeedbackAction? action,
    Duration? duration,
    String? deduplicationKey,
  }) {
    final messenger = messengerKey.currentState;
    if (messenger == null || message.trim().isEmpty) return;

    final now = DateTime.now();
    _recentKeys.removeWhere(
      (_, shownAt) => now.difference(shownAt) > const Duration(seconds: 3),
    );
    if (deduplicationKey case final key?) {
      final previous = _recentKeys[key];
      if (previous != null &&
          now.difference(previous) <= const Duration(seconds: 3)) {
        return;
      }
      _recentKeys[key] = now;
    }

    final icon = switch (severity) {
      AppFeedbackSeverity.success => Icons.check_circle_outline,
      AppFeedbackSeverity.info => Icons.info_outline,
      AppFeedbackSeverity.warning => Icons.warning_amber_rounded,
      AppFeedbackSeverity.error => Icons.error_outline,
    };
    final foreground = Theme.of(messenger.context)
        .snackBarTheme
        .contentTextStyle
        ?.color;
    // Keep transient feedback to one visible item plus the newest message;
    // avoid stacking stale notices during rapid navigation or batch actions.
    if (action != null) messenger.hideCurrentSnackBar();
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration:
            duration ??
            (action == null
                ? const Duration(seconds: 4)
                : const Duration(seconds: 8)),
        content: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 20, color: foreground)),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
        action: action == null
            ? null
            : SnackBarAction(label: action.label, onPressed: action.onPressed),
      ),
    );
  }

  static void success(String message, {String? deduplicationKey}) => show(
    message,
    severity: AppFeedbackSeverity.success,
    deduplicationKey: deduplicationKey,
  );

  static void info(String message, {String? deduplicationKey}) => show(
    message,
    severity: AppFeedbackSeverity.info,
    deduplicationKey: deduplicationKey,
  );

  static void warning(String message, {String? deduplicationKey}) => show(
    message,
    severity: AppFeedbackSeverity.warning,
    deduplicationKey: deduplicationKey,
  );

  static void error(String message, {String? deduplicationKey}) => show(
    message,
    severity: AppFeedbackSeverity.error,
    deduplicationKey: deduplicationKey,
  );

  /// Clears the visible message and deduplication state, for example on logout.
  static void clear() {
    messengerKey.currentState?.removeCurrentSnackBar();
    messengerKey.currentState?.clearSnackBars();
    _recentKeys.clear();
  }
}
