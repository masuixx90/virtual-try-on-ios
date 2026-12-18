/// 编译期注入的海外双模式开关（不包含任何密钥）。
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  /// dev_email（免 $99 侧签联调）| apple_google（上架正式登录）
  static const String authMode = String.fromEnvironment(
    'AUTH_MODE',
    defaultValue: 'dev_email',
  );

  /// mock（本地模拟）| apple_iap（StoreKit 2）
  static const String payMode = String.fromEnvironment(
    'PAY_MODE',
    defaultValue: 'mock',
  );

  static bool get isDevAuth => authMode != 'apple_google';
  static bool get isAppleIap => payMode == 'apple_iap';

  static String get base => apiBaseUrl.replaceAll(RegExp(r'/+$'), '');

  static String mediaUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('/')) return '$base$raw';
    return '$base/$raw';
  }
}
