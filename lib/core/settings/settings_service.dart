import 'package:shared_preferences/shared_preferences.dart';

/// Service for persisting user settings (API configuration, etc.)
class SettingsService {
  static const _keyApiUrl = 'api_url';
  static const _keyApiKey = 'api_key';
  static const _keyModel = 'api_model';

  static const defaultApiUrl = 'https://api.deepseek.com/v1';
  static const defaultModel = 'deepseek-chat';

  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  /// API Base URL (e.g. https://api.deepseek.com/v1)
  String get apiUrl => _prefs.getString(_keyApiUrl) ?? defaultApiUrl;
  set apiUrl(String value) => _prefs.setString(_keyApiUrl, value);

  /// API Key
  String get apiKey => _prefs.getString(_keyApiKey) ?? '';
  set apiKey(String value) => _prefs.setString(_keyApiKey, value);

  /// Model name (e.g. deepseek-chat)
  String get model => _prefs.getString(_keyModel) ?? defaultModel;
  set model(String value) => _prefs.setString(_keyModel, value);

  /// Whether the user has configured a valid API key.
  bool get isConfigured => apiKey.isNotEmpty;
}
