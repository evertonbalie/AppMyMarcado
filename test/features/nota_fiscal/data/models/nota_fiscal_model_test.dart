import 'package:app_my_marcado/features/nota_fiscal/data/models/nota_fiscal_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotaFiscalModel.fromJson', () {
    test('lê o contrato principal', () {
      final model = NotaFiscalModel.fromJson({
        'estabelecimento': 'Mercado Central',
        'data_emissao': '2026-11-20T14:30:00Z',
        'valor_total': 25.9,
        'chave_acesso': List.filled(44, '1').join(),
        'itens': [
          {'nome': 'Arroz 5kg', 'quantidade': 1, 'valor_unitario': 25.9, 'valor_total': 25.9},
        ],
      });

      expect(model.estabelecimento, 'Mercado Central');
      expect(model.dataEmissao, isNotNull);
      expect(model.valorTotal, 25.9);
      expect(model.produtos, hasLength(1));
      expect(model.produtos.first.nome, 'Arroz 5kg');
      expect(model.chaveAcesso, hasLength(44));
    });

    test('aceita payload envelopado em data e emitente como objeto', () {
      final model = NotaFiscalModel.fromJson({
        'data': {
          'emitente': {'razao_social': 'Padaria do Bairro'},
          'data': '20/11/2026 14:30',
          'itens': [
            {'descricao': 'Pão francês', 'qtd': '0,5', 'preco': r'R$ 18,00'},
          ],
        },
      });

      expect(model.estabelecimento, 'Padaria do Bairro');
      expect(model.dataEmissao, DateTime(2026, 11, 20, 14, 30));
      expect(model.produtos.single.quantidade, 0.5);
      expect(model.produtos.single.valorUnitario, 18);
      expect(model.produtos.single.valorTotal, 9);
    });

    test('calcula o total a partir dos itens quando ausente', () {
      final model = NotaFiscalModel.fromJson({
        'estabelecimento': 'Loja',
        'itens': [
          {'nome': 'A', 'quantidade': 2, 'valor_unitario': 10},
          {'nome': 'B', 'quantidade': 1, 'valor_unitario': 5.5},
        ],
      });

      expect(model.valorTotal, 25.5);
    });

    test('normaliza chave vazia para null', () {
      final model = NotaFiscalModel.fromJson({
        'estabelecimento': 'Loja',
        'chave_acesso': '   ',
        'itens': const [],
      });

      expect(model.chaveAcesso, isNull);
      expect(model.produtos, isEmpty);
    });

    test('lança FormatException quando itens não é uma lista', () {
      expect(
        () => NotaFiscalModel.fromJson({'estabelecimento': 'Loja', 'itens': 'inválido'}),
        throwsFormatException,
      );
    });

    test('lança FormatException quando um item é inválido', () {
      expect(
        () => NotaFiscalModel.fromJson({
          'estabelecimento': 'Loja',
          'itens': ['inválido'],
        }),
        throwsFormatException,
      );
    });

    test('converte para entidade', () {
      final nota = NotaFiscalModel.fromJson({
        'estabelecimento': 'Loja',
        'valor_total': 12,
        'itens': [
          {'nome': 'Café', 'quantidade': 1, 'valor_total': 12},
        ],
      }).toEntity();

      expect(nota.estabelecimento, 'Loja');
      expect(nota.valorTotal, 12);
      expect(nota.quantidadeItens, 1);
      expect(nota.produtos.single.nome, 'Café');
    });
  });
}
