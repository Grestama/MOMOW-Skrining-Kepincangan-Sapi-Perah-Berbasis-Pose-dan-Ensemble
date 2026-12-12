import '../../screening/data/model_config_loader.dart';

/// Local farmer settings and optional research configuration.
class FarmerProfile {
  const FarmerProfile({
    this.onboardingCompleted = false,
    this.farmerName = 'Sahabat Peternak',
    this.farmName = 'Peternakan Sapi Perah',
    this.notificationsEnabled = true,
    this.reminderDays = 7,
    this.selectedModelMode = ModelSelectionMode.ensemble,
  });

  final bool onboardingCompleted;
  final String farmerName;
  final String farmName;
  final bool notificationsEnabled;
  final int reminderDays;
  final ModelSelectionMode selectedModelMode;

  FarmerProfile copyWith({
    bool? onboardingCompleted,
    String? farmerName,
    String? farmName,
    bool? notificationsEnabled,
    int? reminderDays,
    ModelSelectionMode? selectedModelMode,
  }) {
    return FarmerProfile(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      farmerName: farmerName ?? this.farmerName,
      farmName: farmName ?? this.farmName,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderDays: reminderDays ?? this.reminderDays,
      selectedModelMode: selectedModelMode ?? this.selectedModelMode,
    );
  }
}
