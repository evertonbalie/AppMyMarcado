import '../../domain/entities/produto.dart';
import '../../../../core/utils/json_parsers.dart';

/// Modelo de transporte do item da nota.
class ProdutoModel {
  const ProdutoModel({
    required this.nome,
    required this.quantidade,
    required this.valorUnitario,
    required this.valorTotal,
  });

  factory ProdutoModel.fromJson(Map<String, dynamic> json) {
    final quantidade = parseDouble(json['quantidade'] ?? json['qtd'] ?? json['qtde'], fallback: 1);

    final valorUnitario = parseDouble(
      json['valor_unitario'] ??
          json['valorUnitario'] ??
          json['preco_unitario'] ??
          json['preco'] ??
          json['valor'],
      fallback: 0,
    );

    var valorTotal = parseDouble(
      json['valor_total'] ?? json['valorTotal'] ?? json['total'],
      fallback: 0,
    );

    if (valorTotal <= 0 && valorUnitario > 0) {
      valorTotal = quantidade * valorUnitario;
    }

    return ProdutoModel(
      nome: parseString(
        json['nome'] ?? json['descricao'] ?? json['produto'] ?? json['item'],
        fallback: 'Item sem descrição',
      ),
      quantidade: quantidade <= 0 ? 1 : quantidade,
      valorUnitario: valorUnitario,
      valorTotal: valorTotal,
    );
  }

  final String nome;
  final double quantidade;
  final double valorUnitario;
  final double valorTotal;

  Produto toEntity() {
    return Produto(
      nome: nome,
      quantidade: quantidade,
      valorUnitario: valorUnitario,
      valorTotal: valorTotal,
    );
  }
}
