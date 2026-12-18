/// Endereço e chave da API My_mercado escolhidos pelo usuário.
class ApiSettings {
  const ApiSettings({required this.baseUrl, required this.apiKey});

  /// URL base, sem barra no final. Ex.: http://192.168.0.10/My_mercado/api
  final String baseUrl;

  /// Valor enviado no header X-API-Key.
  final String apiKey;
}

/// Regras da URL da API.
///
/// HTTPS é aceito em qualquer endereço. HTTP só é aceito na rede local
/// (localhost, 10.x, 172.16-31.x, 192.168.x, 169.254.x e nomes .local,
/// .lan, .test, .home.arpa), para a chave da API não trafegar aberta
/// pela internet.
abstract final class ApiUrl {
  /// Remove espaços, barras finais e um eventual "/v1" ou "/v1/health"
  /// colado por engano.
  static String normalizar(String raw) {
    var url = raw.trim();
    if (url.isNotEmpty && !url.contains('://')) {
      url = 'http://$url';
    }
    url = url.replaceAll(RegExp(r'/+$'), '');
    url = url.replaceAll(RegExp(r'/v1(/health)?$', caseSensitive: false), '');
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  /// Retorna a mensagem de erro ou `null` quando a URL é válida.
  static String? validar(String url) {
    if (url.isEmpty) {
      return 'Informe o endereço da API.';
    }

    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) {
      return 'Endereço inválido.';
    }
    if (uri.userInfo.isNotEmpty) {
      return 'Não coloque usuário ou senha no endereço.';
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return null;
    }
    if (scheme != 'http') {
      return 'O endereço deve começar com http:// ou https://';
    }
    if (!hostLocal(uri.host)) {
      return 'Sem HTTPS, só são aceitos endereços da rede local '
          '(ex.: 192.168.0.10). Na internet use https://';
    }
    return null;
  }

  static bool hostLocal(String rawHost) {
    final host = rawHost.toLowerCase();

    if (host == 'localhost' || host == '::1' || host == '[::1]') {
      return true;
    }

    const sufixosLocais = ['.local', '.lan', '.test', '.home.arpa', '.localhost'];
    if (sufixosLocais.any(host.endsWith)) {
      return true;
    }

    final partes = host.split('.');
    if (partes.length != 4) {
      return false;
    }
    final numeros = partes.map(int.tryParse).toList();
    if (numeros.any((n) => n == null || n < 0 || n > 255)) {
      return false;
    }

    final a = numeros[0]!;
    final b = numeros[1]!;
    return a == 10 ||
        a == 127 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 169 && b == 254);
  }
}
