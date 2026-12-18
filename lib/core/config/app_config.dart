/// Configurações globais da aplicação.
///
/// A URL da API e a chave são informadas pelo usuário na tela de
/// Configurações e ficam no armazenamento criptografado do aparelho.
/// `API_BASE_URL` serve apenas como sugestão no primeiro acesso:
///
/// flutter run \
///   --dart-define=API_BASE_URL=http://192.168.0.10/My_mercado/laravel-api/public/api \
///   --dart-define=ENABLE_CERT_PINNING=true \
///   --dart-define=PINNED_HOSTS=api.suaempresa.com.br \
///   --dart-define=PINNED_CERT_SHA256=`<base64-sha256-do-DER>`
abstract final class AppConfig {
  /// URL sugerida na primeira configuração (pode ficar vazia).
  static const String apiBaseUrlSugerida = String.fromEnvironment('API_BASE_URL');

  /// Exemplo exibido no campo de URL.
  static const String exemploUrl = 'http://192.168.0.10/My_mercado/laravel-api/public/api';

  /// Tempo máximo para estabelecer a conexão TCP/TLS.
  static const Duration connectTimeout = Duration(seconds: 15);

  /// Tempo máximo para enviar o corpo da requisição.
  static const Duration sendTimeout = Duration(seconds: 15);

  /// Tempo máximo para receber a resposta da API.
  static const Duration receiveTimeout = Duration(seconds: 25);

  /// Chaves usadas exclusivamente no flutter_secure_storage.
  static const String accessTokenKey = 'mymarcado.access_token';
  static const String apiKeyKey = 'mymarcado.api_key';
  static const String baseUrlKey = 'mymarcado.base_url';

  /// Habilita a verificação adicional do certificado (leaf certificate).
  ///
  /// Quando habilitado, `PINNED_HOSTS` e `PINNED_CERT_SHA256` precisam ser
  /// informados. Os pins são o SHA-256 em Base64 do certificado DER,
  /// permitindo inclusive pins de backup para facilitar a rotação.
  static const bool certificatePinningEnabled = bool.fromEnvironment('ENABLE_CERT_PINNING');

  static const String _pinnedHostsRaw = String.fromEnvironment('PINNED_HOSTS');
  static const String _pinnedPinsRaw = String.fromEnvironment('PINNED_CERT_SHA256');

  /// Hosts para os quais o pin será aplicado.
  static List<String> get pinnedHosts => _parseCsv(_pinnedHostsRaw);

  /// Lista de pins aceitos (o atual e, preferencialmente, um de backup).
  static List<String> get pinnedCertificateSha256 => _parseCsv(_pinnedPinsRaw);

  static List<String> _parseCsv(String raw) {
    return raw
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
  }
}
