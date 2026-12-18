/// Origem do código lido pelo scanner.
enum TipoCodigoFiscal {
  /// URL oficial do QR Code da NFC-e.
  urlNfce('url_nfce'),

  /// Chave de acesso de 44 dígitos da NF-e/NFC-e.
  chaveNfe('chave_nfe');

  const TipoCodigoFiscal(this.valorApi);

  /// Valor enviado à API.
  final String valorApi;
}

/// Código fiscal já validado e sanitizado.
class CodigoFiscal {
  const CodigoFiscal._({required this.valor, required this.tipo, this.chaveAcesso});

  /// Cria um código a partir de uma chave de 44 dígitos.
  factory CodigoFiscal.chave(String chave) {
    return CodigoFiscal._(valor: chave, tipo: TipoCodigoFiscal.chaveNfe, chaveAcesso: chave);
  }

  /// Cria um código a partir de uma URL HTTPS de NFC-e.
  factory CodigoFiscal.url(String url, {String? chaveAcesso}) {
    return CodigoFiscal._(valor: url, tipo: TipoCodigoFiscal.urlNfce, chaveAcesso: chaveAcesso);
  }

  /// URL completa ou chave de 44 dígitos.
  final String valor;

  final TipoCodigoFiscal tipo;

  /// Chave extraída da URL, quando disponível.
  final String? chaveAcesso;
}
