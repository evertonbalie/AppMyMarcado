import '../../core/utils/json_parsers.dart';

/// Um item vendido (cada linha da tabela de vendas).
class Venda {
  const Venda({
    required this.id,
    required this.nomeProduto,
    required this.quantidade,
    required this.precoUnitario,
    required this.valorTotal,
    required this.valorRecebido,
    required this.troco,
    required this.dataVenda,
    required this.fechado,
  });

  factory Venda.fromJson(Map<String, dynamic> json) {
    return Venda(
      id: parseInt(json['id']),
      nomeProduto: parseString(json['nome_produto'], fallback: 'Produto'),
      quantidade: parseDouble(json['quantidade']),
      precoUnitario: parseDouble(json['preco_unitario']),
      valorTotal: parseDouble(json['valor_total']),
      valorRecebido: parseDouble(json['valor_recebido']),
      troco: parseDouble(json['troco']),
      dataVenda: parseDate(json['data_venda']),
      fechado: parseBool(json['fechado']),
    );
  }

  final int id;
  final String nomeProduto;
  final double quantidade;
  final double precoUnitario;
  final double valorTotal;
  final double valorRecebido;
  final double troco;
  final DateTime? dataVenda;
  final bool fechado;
}

/// Resposta de `POST /v1/vendas`.
class VendaRegistrada {
  const VendaRegistrada({
    required this.total,
    required this.valorRecebido,
    required this.troco,
    required this.itens,
  });

  factory VendaRegistrada.fromJson(Map<String, dynamic> json) {
    return VendaRegistrada(
      total: parseDouble(json['total']),
      valorRecebido: parseDouble(json['valor_recebido']),
      troco: parseDouble(json['troco']),
      itens: parseList(json['itens'], Venda.fromJson),
    );
  }

  final double total;
  final double valorRecebido;
  final double troco;
  final List<Venda> itens;
}

/// Item que será enviado em `POST /v1/vendas`.
class ItemVendaEnvio {
  const ItemVendaEnvio({
    this.produtoId,
    this.nomeProduto,
    required this.quantidade,
    this.precoUnitario,
  });

  final int? produtoId;
  final String? nomeProduto;
  final double quantidade;
  final double? precoUnitario;

  Map<String, dynamic> toJson() => {
    if (produtoId != null) 'produto_id': produtoId else 'nome_produto': nomeProduto,
    'quantidade': quantidade,
    if (precoUnitario != null) 'preco_unitario': precoUnitario,
  };
}

class CaixaProduto {
  const CaixaProduto({
    required this.nomeProduto,
    required this.precoUnitario,
    required this.totalQtd,
    required this.totalValor,
  });

  factory CaixaProduto.fromJson(Map<String, dynamic> json) {
    return CaixaProduto(
      nomeProduto: parseString(json['nome_produto'], fallback: 'Produto'),
      precoUnitario: parseDouble(json['preco_unitario']),
      totalQtd: parseDouble(json['total_qtd']),
      totalValor: parseDouble(json['total_valor']),
    );
  }

  final String nomeProduto;
  final double precoUnitario;
  final double totalQtd;
  final double totalValor;
}

/// Resposta de `GET /v1/caixa/resumo`.
class CaixaResumo {
  const CaixaResumo({
    required this.totalValor,
    required this.totalItens,
    required this.totalVendas,
    required this.porProduto,
  });

  factory CaixaResumo.fromJson(Map<String, dynamic> json) {
    return CaixaResumo(
      totalValor: parseDouble(json['total_valor']),
      totalItens: parseDouble(json['total_itens']),
      totalVendas: parseInt(json['total_vendas']),
      porProduto: parseList(json['por_produto'], CaixaProduto.fromJson),
    );
  }

  final double totalValor;
  final double totalItens;
  final int totalVendas;
  final List<CaixaProduto> porProduto;
}

/// Resposta de `POST /v1/caixa/fechamento`.
class FechamentoCaixa {
  const FechamentoCaixa({required this.vendasFechadasAgora, required this.totalValor});

  factory FechamentoCaixa.fromJson(Map<String, dynamic> json) {
    return FechamentoCaixa(
      vendasFechadasAgora: parseInt(json['vendas_fechadas_agora']),
      totalValor: parseDouble(json['total_valor']),
    );
  }

  final int vendasFechadasAgora;
  final double totalValor;
}
