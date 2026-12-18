import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/api_settings.dart';
import '../config/app_config.dart';

/// Armazenamento seguro da URL e da chave da API.
///
/// Usa o KeyStore/EncryptedSharedPreferences do Android por meio do
/// flutter_secure_storage. Nenhuma credencial é gravada em SharedPreferences.
class SecureTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(migrateWithBackup: true));

  final FlutterSecureStorage _storage;

  /// Lê a configuração salva, ou `null` se o app ainda não foi configurado.
  Future<ApiSettings?> readSettings() async {
    final baseUrl = await _read(AppConfig.baseUrlKey);
    final apiKey = await _read(AppConfig.apiKeyKey);
    if (baseUrl == null || apiKey == null) {
      return null;
    }
    return ApiSettings(baseUrl: baseUrl, apiKey: apiKey);
  }

  Future<void> saveSettings(ApiSettings settings) async {
    await _write(AppConfig.baseUrlKey, settings.baseUrl);
    await _write(AppConfig.apiKeyKey, settings.apiKey);
  }

  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: AppConfig.accessTokenKey),
      _storage.delete(key: AppConfig.apiKeyKey),
      _storage.delete(key: AppConfig.baseUrlKey),
    ]);
  }

  Future<String?> _read(String key) async {
    final value = await _storage.read(key: key);
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return value;
  }

  Future<void> _write(String key, String value) {
    return _storage.write(key: key, value: value.trim());
  }
}
