class ForzaProfile {
  const ForzaProfile({required this.fullName, this.useGoogleName = false});

  final String fullName;
  final bool useGoogleName;
}

class TrainingSettings {
  const TrainingSettings({
    this.trainingDays = const {
      DateTime.monday,
      DateTime.wednesday,
      DateTime.friday,
      DateTime.saturday,
    },
    this.sessionMinutes = 45,
    this.goal = 'Ganar fuerza',
    this.experience = 'Estoy empezando',
    this.equipment = const {'Mancuernas', 'Barra'},
    this.avoidedExerciseIds = const {},
  });

  final Set<int> trainingDays;
  final int sessionMinutes;
  final String goal;
  final String experience;
  final Set<String> equipment;
  final Set<String> avoidedExerciseIds;

  int get daysPerWeek => trainingDays.length;
}

class AppPreferences {
  const AppPreferences({
    this.weightUnit = 'kg',
    this.weekStartsOn = 'Lunes',
    this.hapticsEnabled = true,
    this.showNavigationLabels = true,
  });

  final String weightUnit;
  final String weekStartsOn;
  final bool hapticsEnabled;
  final bool showNavigationLabels;
}

class NotificationSettings {
  const NotificationSettings({
    this.workoutReminders = false,
    this.reminderHour = 18,
    this.reminderMinute = 0,
    this.mealReminders = false,
    this.mealReminderHour = 12,
    this.mealReminderMinute = 30,
    this.hydrationReminders = false,
    this.hydrationReminderHour = 10,
    this.hydrationReminderMinute = 0,
    this.reminderDays = const {1, 2, 3, 4, 5, 6, 7},
  });

  final bool workoutReminders;
  final int reminderHour;
  final int reminderMinute;
  final bool mealReminders;
  final int mealReminderHour;
  final int mealReminderMinute;
  final bool hydrationReminders;
  final int hydrationReminderHour;
  final int hydrationReminderMinute;
  final Set<int> reminderDays;
}

class PrivacySettings {
  const PrivacySettings({
    this.privateProfile = true,
    this.shareWorkoutActivity = false,
  });

  final bool privateProfile;
  final bool shareWorkoutActivity;
}
