/// Rotas da API REST.
///
/// Para trocar POST por GET, altere apenas o [NotaFiscalRemoteDataSourceImpl]
/// e mantenha o restante da aplicação inalterado.
abstract final class ApiEndpoints {
  /// Consulta uma NFC-e (URL) ou NF-e (chave de 44 dígitos).
  static const String consultarNota = '/v1/notas/consultar';
}
