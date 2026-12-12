import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/momow_database.dart';
import '../../../core/storage/media_storage_service.dart';
import '../../screening/data/model_config_loader.dart';
import '../domain/farmer_profile.dart';

class ProfileRepository {
  ProfileRepository({
    required SharedPreferences prefs,
    required MomowDatabase db,
    required MediaStorageService mediaStorage,
  })  : _prefs = prefs,
        _db = db,
        _mediaStorage = mediaStorage;

  static const _kOnboardingCompleted = 'momow_onboarding_completed';
  static const _kFarmerName = 'momow_farmer_name';
  static const _kFarmName = 'momow_farm_name';
  static const _kNotificationsEnabled = 'momow_notifications_enabled';
  static const _kReminderDays = 'momow_reminder_days';
  static const _kSelectedModel = 'momow_selected_model_mode';

  final SharedPreferences _prefs;
  final MomowDatabase _db;
  final MediaStorageService _mediaStorage;

  FarmerProfile load() {
    return FarmerProfile(
      onboardingCompleted: _prefs.getBool(_kOnboardingCompleted) ?? false,
      farmerName: _prefs.getString(_kFarmerName) ?? 'Sahabat Peternak',
      farmName: _prefs.getString(_kFarmName) ?? 'Peternakan Sapi Perah',
      notificationsEnabled: _prefs.getBool(_kNotificationsEnabled) ?? true,
      reminderDays: _prefs.getInt(_kReminderDays) ?? 7,
      selectedModelMode: ModelSelectionMode.fromKey(
        _prefs.getString(_kSelectedModel),
      ),
    );
  }

  Future<FarmerProfile> saveProfile(FarmerProfile profile) async {
    await _prefs.setBool(_kOnboardingCompleted, profile.onboardingCompleted);
    await _prefs.setString(_kFarmerName, profile.farmerName.trim());
    await _prefs.setString(_kFarmName, profile.farmName.trim());
    await _prefs.setBool(_kNotificationsEnabled, profile.notificationsEnabled);
    await _prefs.setInt(_kReminderDays, profile.reminderDays);
    await _prefs.setString(
      _kSelectedModel,
      profile.selectedModelMode.configKey,
    );
    return load();
  }

  Future<FarmerProfile> completeOnboarding() =>
      saveProfile(load().copyWith(onboardingCompleted: true));

  Future<FarmerProfile> resetAllLocalData() async {
    await _db.clearAllData();
    await _mediaStorage.clearAllMedia();
    await _prefs.remove(_kFarmerName);
    await _prefs.remove(_kFarmName);
    await _prefs.remove(_kNotificationsEnabled);
    await _prefs.remove(_kReminderDays);
    await _prefs.remove(_kSelectedModel);
    return load();
  }
}
