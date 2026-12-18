import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import '../core/utils/app_formatters.dart';
import '../core/utils/json_parsers.dart';
import 'models/compra.dart';
import 'models/nota_recebida.dart';
import 'models/pagina.dart';
import 'models/produto.dart';
import 'models/venda.dart';

/// Todas as rotas da API My_mercado (`/v1/...`).
class MercadoApi {
  const MercadoApi(this._client);

  final ApiClient _client;

  // ---------------------------------------------------------------- Sistema

  /// `GET /v1/health` (público). Retorna a hora do servidor.
  Future<Map<String, dynamic>> health() async {
    return _objeto(await _client.get<dynamic>('/v1/health'));
  }

  // --------------------------------------------------------------- Produtos

  Future<Pagina<ProdutoInfo>> produtos({
    String? busca,
    bool comEstoque = false,
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _client.get<dynamic>(
      '/v1/produtos',
      queryParameters: {
        'busca': busca,
        if (comEstoque) 'com_estoque': 1,
        'page': page,
        'per_page': perPage,
      },
    );
    return Pagina.fromJson(_corpo(response.data), ProdutoInfo.fromJson);
  }

  Future<ProdutoDetalhe> produto(int id) async {
    return ProdutoDetalhe.fromJson(_objeto(await _client.get<dynamic>('/v1/produtos/$id')));
  }

  /// Busca pelo código de barras. Retorna `null` se não existir.
  Future<ProdutoDetalhe?> produtoPorCodigo(String ean) async {
    try {
      final response = await _client.get<dynamic>(
        '/v1/produtos/codigo/${Uri.encodeComponent(ean)}',
      );
      return ProdutoDetalhe.fromJson(_objeto(response));
    } on AppException catch (e) {
      if (e.type == AppExceptionType.notFound) {
        return null;
      }
      rethrow;
    }
  }

  /// Altera preço de venda e/ou código de barras.
  /// [codigoBarras] vazio limpa o código.
  Future<ProdutoDetalhe> atualizarProduto(
    int id, {
    double? precoVenda,
    String? codigoBarras,
  }) async {
    final response = await _client.patch<dynamic>(
      '/v1/produtos/$id',
      data: {
        'preco_venda': ?precoVenda,
        if (codigoBarras != null) 'codigo_barras': codigoBarras.isEmpty ? null : codigoBarras,
      },
    );
    return ProdutoDetalhe.fromJson(_objeto(response));
  }

  Future<List<Lote>> lotes(int id, {bool todos = false}) async {
    final response = await _client.get<dynamic>(
      '/v1/produtos/$id/lotes',
      queryParameters: {if (todos) 'todos': 1},
    );
    return parseList(_corpo(response.data)['data'], Lote.fromJson);
  }

  Future<MovimentacaoResultado> movimentar(
    int id, {
    required OperacaoEstoque operacao,
    required double quantidade,
    DateTime? validade,
  }) async {
    final response = await _client.post<dynamic>(
      '/v1/produtos/$id/movimentacoes',
      data: {
        'operacao': operacao.valorApi,
        'quantidade': quantidade,
        if (validade != null && operacao != OperacaoEstoque.saida)
          'validade': AppFormatters.dataApi(validade),
      },
    );
    return MovimentacaoResultado.fromJson(_objeto(response));
  }

  Future<List<LoteVencendo>> vencendo({int dias = 30}) async {
    final response = await _client.get<dynamic>(
      '/v1/estoque/vencendo',
      queryParameters: {'dias': dias},
    );
    return parseList(_corpo(response.data)['data'], LoteVencendo.fromJson);
  }

  // ---------------------------------------------------------------- Compras

  Future<Pagina<Compra>> compras({
    String? produto,
    String? local,
    String? codigoBarras,
    DateTime? dataInicio,
    DateTime? dataFim,
    String orderBy = 'data_emissao',
    String orderDir = 'desc',
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _client.get<dynamic>(
      '/v1/compras',
      queryParameters: {
        'produto': produto,
        'local': local,
        'codigo_barras': codigoBarras,
        if (dataInicio != null) 'data_inicio': AppFormatters.dataApi(dataInicio),
        if (dataFim != null) 'data_fim': AppFormatters.dataApi(dataFim),
        'order_by': orderBy,
        'order_dir': orderDir,
        'page': page,
        'per_page': perPage,
      },
    );
    return Pagina.fromJson(_corpo(response.data), Compra.fromJson);
  }

  // ------------------------------------------------------------------ Notas

  /// Envia a chave (44 dígitos) ou a URL do QR Code para a fila.
  Future<NotaRecebida> enviarNota({String? chave, String? url}) async {
    final response = await _client.post<dynamic>(
      '/v1/notas',
      data: {'chave': ?chave, if (chave == null && url != null) 'url': url, 'origem': 'android'},
    );
    return NotaRecebida.fromJson(_objeto(response));
  }

  Future<Pagina<NotaRecebida>> notasRecebidas({
    StatusNota? status,
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _client.get<dynamic>(
      '/v1/notas/recebidas',
      queryParameters: {'status': status?.valorApi, 'page': page, 'per_page': perPage},
    );
    return Pagina.fromJson(_corpo(response.data), NotaRecebida.fromJson);
  }

  Future<NotaRecebida> atualizarNotaRecebida(
    int id, {
    required StatusNota status,
    String? mensagem,
  }) async {
    final response = await _client.patch<dynamic>(
      '/v1/notas/recebidas/$id',
      data: {
        'status': status.valorApi,
        'mensagem': (mensagem == null || mensagem.trim().isEmpty) ? null : mensagem.trim(),
      },
    );
    return NotaRecebida.fromJson(_objeto(response));
  }

  /// `GET /v1/notas/{chave}`: corpo bruto, lido pelo NotaFiscalModel.
  Future<Map<String, dynamic>> notaCompleta(String chave) async {
    return _objeto(await _client.get<dynamic>('/v1/notas/$chave'));
  }

  // ----------------------------------------------------------------- Preços

  Future<EstatisticasPreco> estatisticasPreco(String produto) async {
    final response = await _client.get<dynamic>(
      '/v1/precos/estatisticas',
      queryParameters: {'produto': produto},
    );
    return EstatisticasPreco.fromJson(_objeto(response));
  }

  Future<List<PontoPreco>> historicoPreco(String produto) async {
    final response = await _client.get<dynamic>(
      '/v1/precos/historico',
      queryParameters: {'produto': produto},
    );
    return parseList(_corpo(response.data)['data'], PontoPreco.fromJson);
  }

  Future<List<Compra>> melhoresPrecos(String produto, {int limit = 10}) async {
    final response = await _client.get<dynamic>(
      '/v1/precos/melhores',
      queryParameters: {'produto': produto, 'limit': limit},
    );
    return parseList(_corpo(response.data)['data'], Compra.fromJson);
  }

  // ----------------------------------------------------------- Vendas/Caixa

  Future<Pagina<Venda>> vendas({required DateTime data, int page = 1, int perPage = 100}) async {
    final response = await _client.get<dynamic>(
      '/v1/vendas',
      queryParameters: {'data': AppFormatters.dataApi(data), 'page': page, 'per_page': perPage},
    );
    return Pagina.fromJson(_corpo(response.data), Venda.fromJson);
  }

  Future<VendaRegistrada> registrarVenda(
    List<ItemVendaEnvio> itens, {
    double? valorRecebido,
  }) async {
    final response = await _client.post<dynamic>(
      '/v1/vendas',
      data: {
        'itens': itens.map((i) => i.toJson()).toList(),
        if (valorRecebido != null && valorRecebido > 0) 'valor_recebido': valorRecebido,
      },
    );
    return VendaRegistrada.fromJson(_objeto(response));
  }

  /// Estorna a venda: devolve o estoque e apaga o registro.
  Future<void> estornarVenda(int id) async {
    await _client.delete<dynamic>('/v1/vendas/$id');
  }

  Future<CaixaResumo> caixaResumo({required DateTime data}) async {
    final response = await _client.get<dynamic>(
      '/v1/caixa/resumo',
      queryParameters: {'data': AppFormatters.dataApi(data)},
    );
    return CaixaResumo.fromJson(_objeto(response));
  }

  Future<FechamentoCaixa> fecharCaixa({required DateTime data}) async {
    final response = await _client.post<dynamic>(
      '/v1/caixa/fechamento',
      data: {'data': AppFormatters.dataApi(data)},
    );
    return FechamentoCaixa.fromJson(_objeto(response));
  }

  // ------------------------------------------------------------- Relatórios

  Future<Pagina<RelatorioItem>> relatorioProdutos({
    String? busca,
    bool comEstoque = false,
    int page = 1,
    int perPage = 100,
  }) async {
    final response = await _client.get<dynamic>(
      '/v1/relatorios/produtos',
      queryParameters: {
        'busca': busca,
        if (comEstoque) 'com_estoque': 1,
        'page': page,
        'per_page': perPage,
      },
    );
    return Pagina.fromJson(_corpo(response.data), RelatorioItem.fromJson);
  }

  // ---------------------------------------------------------------- Helpers

  static Map<String, dynamic> _corpo(Object? body) {
    final map = parseJsonMap(body);
    if (map == null) {
      throw const AppException(AppExceptionType.invalidResponse);
    }
    return map;
  }

  /// Extrai o objeto de `{"data": {...}}`.
  static Map<String, dynamic> _objeto(dynamic response) {
    final data = parseJsonMap(_corpo(response.data)['data']);
    if (data == null) {
      throw const AppException(AppExceptionType.invalidResponse);
    }
    return data;
  }
}
