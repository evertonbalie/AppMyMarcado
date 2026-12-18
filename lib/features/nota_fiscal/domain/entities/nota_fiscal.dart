import 'produto.dart';

/// Resumo de uma NFC-e/NF-e importada.
class NotaFiscal {
  const NotaFiscal({
    required this.estabelecimento,
    required this.dataEmissao,
    required this.valorTotal,
    required this.produtos,
    this.chaveAcesso,
    this.numeroNota,
    this.urlConsulta,
  });

  final String estabelecimento;
  final DateTime? dataEmissao;
  final double valorTotal;
  final List<Produto> produtos;
  final String? chaveAcesso;
  final String? numeroNota;

  /// Link da consulta pública na SEFA.
  final String? urlConsulta;

  int get quantidadeItens => produtos.length;
}
