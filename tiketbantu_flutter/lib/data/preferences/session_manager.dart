import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/role.dart';

class SessionManager {
  SessionManager(this._prefs);

  final SharedPreferences _prefs;

  static const _keyUserId = 'session_user_id';
  static const _keyRole = 'session_role';
  static const _keyIsLoggedIn = 'session_is_logged_in';

  int get userId => _prefs.getInt(_keyUserId) ?? 1;

  Role get role => Role.fromDb(_prefs.getString(_keyRole) ?? 'PELAPOR');

  bool get isLoggedIn => _prefs.getBool(_keyIsLoggedIn) ?? true;

  Future<void> saveSession({
    required int userId,
    required Role role,
  }) async {
    await _prefs.setInt(_keyUserId, userId);
    await _prefs.setString(_keyRole, role.dbValue);
    await _prefs.setBool(_keyIsLoggedIn, true);
  }

  Future<void> clearSession() async {
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyRole);
    await _prefs.setBool(_keyIsLoggedIn, false);
  }
}
