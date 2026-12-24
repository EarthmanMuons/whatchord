import 'package:shared_preferences/shared_preferences.dart';

/// Where the app keeps its settings on the device.
///
/// Every setting is read through this rather than through [SharedPreferences],
/// so that clearing the store and invalidating its provider resets them all.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  String? getString(String key) => _prefs.getString(key);
  bool? getBool(String key) => _prefs.getBool(key);
  int? getInt(String key) => _prefs.getInt(key);
  double? getDouble(String key) => _prefs.getDouble(key);

  /// The value saved by [setEnum], or null when it is missing or unknown.
  ///
  /// Values are saved by name, so renaming one forgets the choice of everybody
  /// who made it.
  T? getEnum<T extends Enum>(String key, List<T> values) =>
      values.asNameMap()[getString(key)];

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);
  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);
  Future<void> setEnum(String key, Enum value) => setString(key, value.name);

  Future<void> remove(String key) => _prefs.remove(key);
  Future<void> clear() => _prefs.clear();
}
