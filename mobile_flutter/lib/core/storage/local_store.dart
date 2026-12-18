import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 仅保存登录态与偏好，不保存任何密钥。
class LocalStore {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get prefs => _prefs;

  static String? get token => _prefs.getString('token');
  static set token(String? value) => value == null ? _prefs.remove('token') : _prefs.setString('token', value);

  static String get userId => _prefs.getString('user_id') ?? '';
  static set userId(String value) => _prefs.setString('user_id', value);

  static String get nickname => _prefs.getString('nickname') ?? '';
  static set nickname(String value) => _prefs.setString('nickname', value);

  static String get avatarUrl => _prefs.getString('avatar_url') ?? '';
  static set avatarUrl(String value) => _prefs.setString('avatar_url', value);

  static int get themeModeIndex => _prefs.getInt('theme_mode_index') ?? 0;
  static set themeModeIndex(int value) => _prefs.setInt('theme_mode_index', value);

  static int get accentIndex => _prefs.getInt('accent_index') ?? 0;
  static set accentIndex(int value) => _prefs.setInt('accent_index', value);

  static String get localeCode => _prefs.getString('locale_code') ?? '';
  static set localeCode(String value) => _prefs.setString('locale_code', value);

  static bool get agreed => _prefs.getBool('agreed') ?? false;
  static set agreed(bool value) => _prefs.setBool('agreed', value);

  /// 启动配置 SWR 缓存：仅保存公共配置，剔除用户态与时间戳。
  static Map<String, dynamic>? get bootstrapCache {
    final raw = _prefs.getString('bootstrap_json');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static set bootstrapCache(Map<String, dynamic> data) {
    final copy = Map<String, dynamic>.from(data)
      ..remove('user')
      ..remove('user_growth')
      ..remove('server_time');
    _prefs.setString('bootstrap_json', jsonEncode(copy));
  }

  /// 最近一次登录用户快照，用于冷启动立即恢复登录态。
  static Map<String, dynamic>? get userJson {
    final raw = _prefs.getString('user_json');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static set userJson(Map<String, dynamic> value) =>
      _prefs.setString('user_json', jsonEncode(value));

  static Future<void> clearAuth() async {
    await _prefs.remove('token');
    await _prefs.remove('user_id');
    await _prefs.remove('nickname');
    await _prefs.remove('avatar_url');
    await _prefs.remove('user_json');
  }
}
