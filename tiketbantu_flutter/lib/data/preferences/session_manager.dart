import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/role.dart';

/// Persists local authentication session state using [SharedPreferences].
class SessionManager {
  SessionManager(this._prefs);

  final SharedPreferences _prefs;

  static const keyUserId = 'session_user_id';
  static const keyRole = 'session_role';
  static const keyUserName = 'session_user_name';
  static const keyUserEmail = 'session_user_email';
  static const keySessionToken = 'session_token';
  static const keyIsLoggedIn = 'session_is_logged_in';

  int get userId => _prefs.getInt(keyUserId) ?? 0;

  Role get role => Role.fromDb(_prefs.getString(keyRole) ?? Role.pelapor.dbValue);

  String? get userName => _prefs.getString(keyUserName);

  String? get userEmail => _prefs.getString(keyUserEmail);

  String? get sessionToken => _prefs.getString(keySessionToken);

  bool get isLoggedIn => _prefs.getBool(keyIsLoggedIn) ?? false;

  /// Returns true when a valid local session is active in SharedPreferences.
  bool get hasValidSession => isLoggedIn && (_prefs.getInt(keyUserId) ?? 0) > 0;

  Future<void> saveSession({
    required int userId,
    required Role role,
    String? userName,
    String? userEmail,
    String? sessionToken,
  }) async {
    final token = (sessionToken != null && sessionToken.trim().isNotEmpty)
        ? sessionToken.trim()
        : _generateLocalToken(userId: userId, role: role);

    await _prefs.setInt(keyUserId, userId);
    await _prefs.setString(keyRole, role.dbValue);
    if (userName != null && userName.trim().isNotEmpty) {
      await _prefs.setString(keyUserName, userName.trim());
    } else {
      await _prefs.remove(keyUserName);
    }
    if (userEmail != null && userEmail.trim().isNotEmpty) {
      await _prefs.setString(keyUserEmail, userEmail.trim().toLowerCase());
    } else {
      await _prefs.remove(keyUserEmail);
    }
    await _prefs.setString(keySessionToken, token);
    await _prefs.setBool(keyIsLoggedIn, true);
  }

  Future<void> clearSession() async {
    await _prefs.remove(keyUserId);
    await _prefs.remove(keyRole);
    await _prefs.remove(keyUserName);
    await _prefs.remove(keyUserEmail);
    await _prefs.remove(keySessionToken);
    await _prefs.setBool(keyIsLoggedIn, false);
  }

  String _generateLocalToken({
    required int userId,
    required Role role,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'tb_local_${role.dbValue.toLowerCase()}_${userId}_$timestamp';
  }
}
