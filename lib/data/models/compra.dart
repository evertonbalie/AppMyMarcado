import '../../core/utils/json_parsers.dart';

/// Item comprado em uma NFC-e importada (`GET /v1/compras`).
class Compra {
  const Compra({
    required this.id,
    required this.produto,
    required this.produtoId,
    required this.codigoBarras,
    required this.preco,
    required this.quantidade,
    required this.unidade,
    required this.valorTotal,
    required this.precoVendaAtual,
    required this.local,
    required this.chave,
    required this.numeroNota,
    required this.dataEmissao,
    required this.dataImportacao,
  });

  factory Compra.fromJson(Map<String, dynamic> json) {
    return Compra(
      id: parseInt(json['id']),
      produto: parseString(json['produto'], fallback: 'Produto'),
      produtoId: parseNullableInt(json['produto_id']),
      codigoBarras: parseNullableString(json['codigo_barras']),
      preco: parseDouble(json['preco']),
      quantidade: parseNullableDouble(json['quantidade']),
      unidade: parseNullableString(json['unidade']),
      valorTotal: parseNullableDouble(json['valor_total']),
      precoVendaAtual: parseNullableDouble(json['preco_venda_atual']),
      local: parseNullableString(json['local']),
      chave: parseNullableString(json['chave']),
      numeroNota: parseNullableString(json['numero_nota']),
      dataEmissao: parseDate(json['data_emissao']),
      dataImportacao: parseDate(json['data_importacao']),
    );
  }

  final int id;
  final String produto;
  final int? produtoId;
  final String? codigoBarras;

  /// Preço unitário pago.
  final double preco;
  final double? quantidade;
  final String? unidade;
  final double? valorTotal;
  final double? precoVendaAtual;
  final String? local;
  final String? chave;
  final String? numeroNota;
  final DateTime? dataEmissao;
  final DateTime? dataImportacao;

  DateTime? get data => dataEmissao ?? dataImportacao;
}

/// Mínimo, média e máximo pagos por um produto.
class EstatisticasPreco {
  const EstatisticasPreco({
    required this.minimo,
    required this.media,
    required this.maximo,
    required this.quantidadeRegistros,
  });

  factory EstatisticasPreco.fromJson(Map<String, dynamic> json) {
    return EstatisticasPreco(
      minimo: parseNullableDouble(json['minimo']),
      media: parseNullableDouble(json['media']),
      maximo: parseNullableDouble(json['maximo']),
      quantidadeRegistros: parseInt(json['quantidade_registros']),
    );
  }

  final double? minimo;
  final double? media;
  final double? maximo;
  final int quantidadeRegistros;
}

/// Ponto da série de preços (`GET /v1/precos/historico`).
class PontoPreco {
  const PontoPreco({
    required this.compraId,
    required this.produto,
    required this.preco,
    required this.local,
    required this.data,
  });

  factory PontoPreco.fromJson(Map<String, dynamic> json) {
    return PontoPreco(
      compraId: parseInt(json['compra_id']),
      produto: parseString(json['produto']),
      preco: parseDouble(json['preco']),
      local: parseNullableString(json['local']),
      data: parseDate(json['data_emissao']) ?? parseDate(json['data_importacao']),
    );
  }

  final int compraId;
  final String produto;
  final double preco;
  final String? local;
  final DateTime? data;
}

/// Linha do relatório de produtos (`GET /v1/relatorios/produtos`).
class RelatorioItem {
  const RelatorioItem({
    required this.id,
    required this.nome,
    required this.codigoBarras,
    required this.precoVenda,
    required this.valorCompra,
    required this.lucroUnitario,
    required this.margemPercentual,
    required this.estoqueTotal,
  });

  factory RelatorioItem.fromJson(Map<String, dynamic> json) {
    return RelatorioItem(
      id: parseInt(json['id']),
      nome: parseString(json['nome_produto'], fallback: 'Produto'),
      codigoBarras: parseNullableString(json['codigo_barras']),
      precoVenda: parseDouble(json['preco_venda']),
      valorCompra: parseNullableDouble(json['valor_compra']),
      lucroUnitario: parseNullableDouble(json['lucro_unitario']),
      margemPercentual: parseNullableDouble(json['margem_percentual']),
      estoqueTotal: parseDouble(json['estoque_total']),
    );
  }

  final int id;
  final String nome;
  final String? codigoBarras;
  final double precoVenda;
  final double? valorCompra;
  final double? lucroUnitario;
  final double? margemPercentual;
  final double estoqueTotal;
}
