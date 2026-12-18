import '../../core/utils/json_parsers.dart';

/// Situação de validade de um lote, como a API classifica.
enum SituacaoLote {
  vencido('vencido', 'Vencido'),
  vence30('vence_em_30_dias', 'Vence em até 30 dias'),
  vence60('vence_em_60_dias', 'Vence em até 60 dias'),
  vence90('vence_em_90_dias', 'Vence em até 90 dias'),
  ok('ok', 'Validade OK'),
  semValidade('sem_validade', 'Sem validade');

  const SituacaoLote(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  static SituacaoLote fromApi(dynamic value) {
    final text = parseString(value);
    return SituacaoLote.values.firstWhere((s) => s.valorApi == text, orElse: () => SituacaoLote.ok);
  }
}

/// Produto da lista (`GET /v1/produtos`).
class ProdutoInfo {
  const ProdutoInfo({
    required this.id,
    required this.nome,
    required this.codigoBarras,
    required this.precoVenda,
    required this.estoqueTotal,
  });

  factory ProdutoInfo.fromJson(Map<String, dynamic> json) {
    return ProdutoInfo(
      id: parseInt(json['id']),
      nome: parseString(json['nome_produto'], fallback: 'Produto sem nome'),
      codigoBarras: parseNullableString(json['codigo_barras']),
      precoVenda: parseDouble(json['preco_venda']),
      estoqueTotal: parseDouble(json['estoque_total']),
    );
  }

  final int id;
  final String nome;
  final String? codigoBarras;
  final double precoVenda;
  final double estoqueTotal;
}

/// Lote de estoque com validade.
class Lote {
  const Lote({
    required this.id,
    required this.validade,
    required this.quantidade,
    required this.diasParaVencer,
    required this.situacao,
  });

  factory Lote.fromJson(Map<String, dynamic> json) {
    return Lote(
      id: parseInt(json['id']),
      validade: parseDate(json['validade']),
      quantidade: parseDouble(json['quantidade']),
      diasParaVencer: parseNullableInt(json['dias_para_vencer']),
      situacao: SituacaoLote.fromApi(json['situacao']),
    );
  }

  final int id;

  /// `null` = lote sem validade.
  final DateTime? validade;
  final double quantidade;
  final int? diasParaVencer;
  final SituacaoLote situacao;
}

class UltimaCompra {
  const UltimaCompra({required this.preco, required this.local, required this.dataEmissao});

  factory UltimaCompra.fromJson(Map<String, dynamic> json) {
    return UltimaCompra(
      preco: parseDouble(json['preco']),
      local: parseNullableString(json['local']),
      dataEmissao: parseDate(json['data_emissao']),
    );
  }

  final double preco;
  final String? local;
  final DateTime? dataEmissao;
}

/// Produto completo (`GET /v1/produtos/{id}`), com lotes e última compra.
class ProdutoDetalhe extends ProdutoInfo {
  const ProdutoDetalhe({
    required super.id,
    required super.nome,
    required super.codigoBarras,
    required super.precoVenda,
    required super.estoqueTotal,
    required this.lotes,
    required this.ultimaCompra,
  });

  factory ProdutoDetalhe.fromJson(Map<String, dynamic> json) {
    final base = ProdutoInfo.fromJson(json);
    final ultima = parseJsonMap(json['ultima_compra']);
    return ProdutoDetalhe(
      id: base.id,
      nome: base.nome,
      codigoBarras: base.codigoBarras,
      precoVenda: base.precoVenda,
      estoqueTotal: base.estoqueTotal,
      lotes: parseList(json['lotes'], Lote.fromJson),
      ultimaCompra: ultima == null ? null : UltimaCompra.fromJson(ultima),
    );
  }

  final List<Lote> lotes;
  final UltimaCompra? ultimaCompra;

  /// Margem sobre o último preço de compra, em %.
  double? get margemPercentual {
    final custo = ultimaCompra?.preco;
    if (custo == null || custo <= 0 || precoVenda <= 0) {
      return null;
    }
    return (precoVenda - custo) / custo * 100;
  }
}

/// Operações de estoque aceitas pela API.
enum OperacaoEstoque {
  entrada('entrada', 'Entrada'),
  saida('saida', 'Saída'),
  ajuste('ajuste', 'Ajuste');

  const OperacaoEstoque(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;
}

/// Resposta de `POST /v1/produtos/{id}/movimentacoes`.
class MovimentacaoResultado {
  const MovimentacaoResultado({
    required this.quantidade,
    required this.quantidadeNaoBaixada,
    required this.produto,
  });

  factory MovimentacaoResultado.fromJson(Map<String, dynamic> json) {
    final produto = parseJsonMap(json['produto']);
    return MovimentacaoResultado(
      quantidade: parseDouble(json['quantidade']),
      quantidadeNaoBaixada: parseDouble(json['quantidade_nao_baixada']),
      produto: produto == null ? null : ProdutoDetalhe.fromJson(produto),
    );
  }

  final double quantidade;
  final double quantidadeNaoBaixada;
  final ProdutoDetalhe? produto;
}

/// Lote perto de vencer (`GET /v1/estoque/vencendo`).
class LoteVencendo {
  const LoteVencendo({
    required this.produtoId,
    required this.nomeProduto,
    required this.loteId,
    required this.validade,
    required this.quantidade,
    required this.diasParaVencer,
    required this.situacao,
  });

  factory LoteVencendo.fromJson(Map<String, dynamic> json) {
    return LoteVencendo(
      produtoId: parseNullableInt(json['produto_id']),
      nomeProduto: parseString(json['nome_produto'], fallback: 'Produto'),
      loteId: parseInt(json['lote_id']),
      validade: parseDate(json['validade']),
      quantidade: parseDouble(json['quantidade']),
      diasParaVencer: parseInt(json['dias_para_vencer']),
      situacao: SituacaoLote.fromApi(json['situacao']),
    );
  }

  final int? produtoId;
  final String nomeProduto;
  final int loteId;
  final DateTime? validade;
  final double quantidade;
  final int diasParaVencer;
  final SituacaoLote situacao;
}
