import '../../domain/entities/nota_fiscal.dart';
import '../../../../core/utils/json_parsers.dart';
import 'produto_model.dart';

/// Modelo de transporte da nota fiscal.
class NotaFiscalModel {
  const NotaFiscalModel({
    required this.estabelecimento,
    required this.dataEmissao,
    required this.valorTotal,
    required this.produtos,
    this.chaveAcesso,
    this.numeroNota,
    this.urlConsulta,
  });

  factory NotaFiscalModel.fromJson(Map<String, dynamic> json) {
    // Alguns backends envelopam o payload em {"data": {...}}.
    final payload = parseJsonMap(json['data']) ?? json;

    final estabelecimentoRaw =
        payload['estabelecimento'] ??
        payload['local'] ??
        payload['emitente'] ??
        payload['nome_estabelecimento'] ??
        payload['loja'];
    final estabelecimentoMap = parseJsonMap(estabelecimentoRaw);

    final estabelecimento = estabelecimentoMap != null
        ? parseString(
            estabelecimentoMap['nome'] ??
                estabelecimentoMap['razao_social'] ??
                estabelecimentoMap['nome_fantasia'] ??
                estabelecimentoMap['fantasia'],
            fallback: 'Estabelecimento',
          )
        : parseString(estabelecimentoRaw, fallback: 'Estabelecimento');

    final itensRaw = payload['itens'] ?? payload['produtos'] ?? payload['items'];

    if (itensRaw is! List) {
      throw const FormatException('Campo "itens" ausente ou inválido.');
    }

    final produtos = <ProdutoModel>[];
    for (final item in itensRaw) {
      final map = parseJsonMap(item);
      if (map == null) {
        throw const FormatException('Item da nota em formato inválido.');
      }
      produtos.add(ProdutoModel.fromJson(map));
    }

    final totalInformado = parseDouble(
      payload['valor_total'] ?? payload['valorTotal'] ?? payload['total'] ?? payload['valor'],
      fallback: 0,
    );

    // Se o total não vier da API, calcula a partir dos itens.
    final valorTotal = totalInformado > 0
        ? totalInformado
        : produtos.fold<double>(0, (sum, item) => sum + item.valorTotal);

    final chaveAcesso = parseString(
      payload['chave_acesso'] ?? payload['chaveAcesso'] ?? payload['chave'],
    );

    return NotaFiscalModel(
      estabelecimento: estabelecimento,
      dataEmissao: parseDate(
        payload['data_emissao'] ??
            payload['dataEmissao'] ??
            payload['emitida_em'] ??
            payload['data'],
      ),
      valorTotal: valorTotal,
      produtos: List<ProdutoModel>.unmodifiable(produtos),
      chaveAcesso: chaveAcesso.isEmpty ? null : chaveAcesso,
      numeroNota: parseNullableString(payload['numero_nota']),
      urlConsulta: parseNullableString(payload['url_consulta']),
    );
  }

  final String estabelecimento;
  final DateTime? dataEmissao;
  final double valorTotal;
  final List<ProdutoModel> produtos;
  final String? chaveAcesso;
  final String? numeroNota;
  final String? urlConsulta;

  NotaFiscal toEntity() {
    return NotaFiscal(
      estabelecimento: estabelecimento,
      dataEmissao: dataEmissao,
      valorTotal: valorTotal,
      produtos: List.unmodifiable(produtos.map((produto) => produto.toEntity())),
      chaveAcesso: chaveAcesso,
      numeroNota: numeroNota,
      urlConsulta: urlConsulta,
    );
  }
}
