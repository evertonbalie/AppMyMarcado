import 'package:app_my_marcado/core/errors/app_exception.dart';
import 'package:app_my_marcado/data/models/compra.dart';
import 'package:app_my_marcado/data/models/nota_recebida.dart';
import 'package:app_my_marcado/data/models/pagina.dart';
import 'package:app_my_marcado/data/models/produto.dart';
import 'package:app_my_marcado/data/models/venda.dart';
import 'package:app_my_marcado/features/nota_fiscal/data/models/nota_fiscal_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Pagina lê data e meta da API', () {
    final pagina = Pagina.fromJson({
      'data': [
        {
          'id': 4,
          'nome_produto': 'VINAGRE',
          'codigo_barras': null,
          'preco_venda': 2.5,
          'estoque_total': 7.0,
        },
      ],
      'meta': {'page': 1, 'per_page': 50, 'total': 815, 'total_pages': 17},
    }, ProdutoInfo.fromJson);

    expect(pagina.itens.single.nome, 'VINAGRE');
    expect(pagina.itens.single.codigoBarras, isNull);
    expect(pagina.total, 815);
    expect(pagina.temMais, isTrue);
  });

  test('ProdutoDetalhe lê lotes, situação e última compra', () {
    final produto = ProdutoDetalhe.fromJson({
      'id': 4,
      'nome_produto': 'ARROZ',
      'codigo_barras': '7891234567895',
      'preco_venda': 6.0,
      'estoque_total': 10,
      'lotes': [
        {
          'id': 1,
          'validade': '2027-03-31',
          'quantidade': 6,
          'dias_para_vencer': 20,
          'situacao': 'vence_em_30_dias',
        },
        {
          'id': 2,
          'validade': null,
          'quantidade': 4,
          'dias_para_vencer': null,
          'situacao': 'sem_validade',
        },
      ],
      'ultima_compra': {
        'preco': 4.0,
        'local': 'Mercado X',
        'data_emissao': '2026-09-09T19:01:10-03:00',
      },
    });

    expect(produto.lotes, hasLength(2));
    expect(produto.lotes.first.situacao, SituacaoLote.vence30);
    expect(produto.lotes.last.validade, isNull);
    expect(produto.ultimaCompra?.preco, 4.0);
    expect(produto.margemPercentual, closeTo(50, 0.001));
  });

  test('Venda, resumo do caixa e nota recebida', () {
    final venda = Venda.fromJson({
      'id': 1,
      'nome_produto': 'ARROZ',
      'quantidade': 2,
      'preco_unitario': 5.5,
      'valor_total': 11,
      'valor_recebido': 20,
      'troco': 9,
      'data_venda': '2026-12-03T10:00:00-03:00',
      'fechado': 0,
    });
    expect(venda.fechado, isFalse);
    expect(venda.valorTotal, 11);

    final resumo = CaixaResumo.fromJson({
      'total_valor': 11,
      'total_itens': 2,
      'total_vendas': 1,
      'por_produto': [
        {'nome_produto': 'ARROZ', 'preco_unitario': 5.5, 'total_qtd': 2, 'total_valor': 11},
      ],
    });
    expect(resumo.porProduto.single.totalQtd, 2);

    final nota = NotaRecebida.fromJson({
      'id': 1,
      'chave': '26260199999999000191650010000001231123456780',
      'tipo': 'nfce',
      'status': 'pendente',
      'ja_recebida': true,
    });
    expect(nota.status, StatusNota.pendente);
    expect(nota.tipoRotulo, 'NFC-e');
    expect(nota.jaRecebida, isTrue);
  });

  test('ItemVendaEnvio envia produto_id e só envia preço quando informado', () {
    expect(const ItemVendaEnvio(produtoId: 4, quantidade: 2).toJson(), {
      'produto_id': 4,
      'quantidade': 2.0,
    });
    expect(const ItemVendaEnvio(produtoId: 4, quantidade: 1, precoUnitario: 5.5).toJson(), {
      'produto_id': 4,
      'quantidade': 1.0,
      'preco_unitario': 5.5,
    });
  });

  test('Compra aceita campos nulos', () {
    final compra = Compra.fromJson({
      'id': 9,
      'produto': 'LEITE',
      'preco': 4.79,
      'quantidade': null,
    });
    expect(compra.quantidade, isNull);
    expect(compra.preco, 4.79);
    expect(compra.data, isNull);
  });

  test('NotaFiscalModel lê o formato de GET /v1/notas/{chave}', () {
    final nota = NotaFiscalModel.fromJson({
      'chave': '26260199999999000191650010000001231123456780',
      'numero_nota': '123',
      'local': 'SUPERMERCADO BOA COMPRA',
      'data_emissao': '2026-09-09T19:01:10-03:00',
      'quantidade_itens': 1,
      'valor_total': 11.0,
      'url_consulta': 'https://app.sefa.pa.gov.br/consulta-nfce/',
      'itens': [
        {'id': 1, 'produto': 'ARROZ', 'preco': 5.5, 'quantidade': 2, 'valor_total': 11.0},
      ],
    }).toEntity();

    expect(nota.estabelecimento, 'SUPERMERCADO BOA COMPRA');
    expect(nota.numeroNota, '123');
    expect(nota.urlConsulta, isNotNull);
    expect(nota.produtos.single.nome, 'ARROZ');
    expect(nota.produtos.single.valorUnitario, 5.5);
  });

  group('AppException.fromDio', () {
    DioException resposta(int status, Object? body) {
      final request = RequestOptions(path: '/v1/vendas');
      return DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: request, statusCode: status, data: body),
      );
    }

    test('422 mostra as mensagens de cada campo', () {
      final e = AppException.fromDio(
        resposta(422, {
          'error': {
            'code': 'validacao',
            'message': 'Dados inválidos.',
            'details': {'quantidade': 'Deve ser maior que 0.'},
          },
        }),
      );
      expect(e.type, AppExceptionType.invalidData);
      expect(e.userMessage, 'Deve ser maior que 0.');
    });

    test('409 usa a mensagem da API', () {
      final e = AppException.fromDio(
        resposta(409, {
          'error': {'code': 'conflito', 'message': 'Caixa já fechado.'},
        }),
      );
      expect(e.type, AppExceptionType.conflict);
      expect(e.userMessage, 'Caixa já fechado.');
    });

    test('401 orienta a conferir a chave', () {
      final e = AppException.fromDio(resposta(401, null));
      expect(e.type, AppExceptionType.unauthorized);
      expect(e.userMessage, contains('Configurações'));
    });
  });
}
