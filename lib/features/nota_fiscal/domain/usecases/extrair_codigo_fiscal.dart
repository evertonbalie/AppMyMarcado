import '../entities/codigo_fiscal.dart';

/// Valida e sanitiza o texto lido pela câmera antes de qualquer requisição.
///
/// Regras de segurança:
/// - aceita apenas 44 dígitos ou URL HTTPS;
/// - exige domínio oficial (por padrão, terminado em .gov.br);
/// - rejeita credenciais embutidas, IPs, portas não padrão, fragmentos e
///   caracteres de controle (inclusive percent-encoded);
/// - limita o tamanho da URL;
/// - extrai a chave de acesso do parâmetro "p" do QR Code da NFC-e.
class ExtrairCodigoFiscal {
  const ExtrairCodigoFiscal({this.dominiosPermitidos = const ['.gov.br']});

  /// Sufixos de domínio aceitos para URLs de NFC-e.
  final List<String> dominiosPermitidos;

  static const int _tamanhoMaximoUrl = 2048;

  static final RegExp _somenteDigitos = RegExp(r'^\d{44}$');
  static final RegExp _caracteresDeControle = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _hostValido = RegExp(
    r'^(?=.{4,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$',
  );
  static final RegExp _ipv4 = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$');
  static final RegExp _chaveNoTexto = RegExp(r'(?<!\d)\d{44}(?!\d)');

  CodigoFiscal? call(String leitura) {
    final valor = leitura.trim();
    if (valor.isEmpty || valor.length > _tamanhoMaximoUrl + 512) {
      return null;
    }

    // Códigos de barras podem vir com espaços/quebras de linha.
    final compacto = valor.replaceAll(RegExp(r'\s+'), '');
    if (_somenteDigitos.hasMatch(compacto)) {
      return CodigoFiscal.chave(compacto);
    }

    if (_caracteresDeControle.hasMatch(valor)) {
      return null;
    }

    // Bloqueia caracteres de controle escondidos via percent-encoding.
    try {
      if (_caracteresDeControle.hasMatch(Uri.decodeFull(valor))) {
        return null;
      }
    } on ArgumentError {
      return null;
    } on FormatException {
      return null;
    }

    if (valor.length > _tamanhoMaximoUrl) {
      return null;
    }

    final uri = Uri.tryParse(valor);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return null;
    }

    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return null;
    }

    // URLs oficiais usam 443; qualquer outra porta é rejeitada.
    if (uri.hasPort && uri.port != 443) {
      return null;
    }

    final host = uri.host.toLowerCase();
    if (_ipv4.hasMatch(host) || !_hostValido.hasMatch(host)) {
      return null;
    }

    if (!_hostPermitido(host)) {
      return null;
    }

    // Preserva a URL original (inclusive barras verticais do parâmetro "p"),
    // removendo apenas o fragmento, que nunca é enviado ao servidor.
    final urlLimpa = valor.split('#').first;
    return CodigoFiscal.url(urlLimpa, chaveAcesso: _extrairChave(uri));
  }

  bool _hostPermitido(String host) {
    for (final sufixo in dominiosPermitidos) {
      final normalizado = sufixo.toLowerCase().trim();
      if (normalizado.isEmpty) {
        continue;
      }

      final comPonto = normalizado.startsWith('.') ? normalizado : '.$normalizado';

      if (host == comPonto.substring(1) || host.endsWith(comPonto)) {
        return true;
      }
    }
    return false;
  }

  String? _extrairChave(Uri uri) {
    const nomesDeParametro = {'p', 'chnfe', 'chave', 'chaveacesso', 'chave_acesso'};

    // O QR Code da NFC-e costuma usar p=CHAVE|versao|ambiente|...
    for (final entry in uri.queryParameters.entries) {
      if (!nomesDeParametro.contains(entry.key.toLowerCase())) {
        continue;
      }

      for (final parte in entry.value.split('|')) {
        final valor = parte.trim();
        if (_somenteDigitos.hasMatch(valor)) {
          return valor;
        }
      }
    }

    for (final segmento in uri.pathSegments) {
      final match = _chaveNoTexto.firstMatch(segmento);
      if (match != null) {
        return match.group(0);
      }
    }

    final match = _chaveNoTexto.firstMatch(uri.toString());
    return match?.group(0);
  }
}
