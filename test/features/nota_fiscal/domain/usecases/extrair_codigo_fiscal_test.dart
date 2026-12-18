import 'package:app_my_marcado/features/nota_fiscal/domain/entities/codigo_fiscal.dart';
import 'package:app_my_marcado/features/nota_fiscal/domain/usecases/extrair_codigo_fiscal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const extrair = ExtrairCodigoFiscal();
  final chave = List.filled(44, '1').join();

  group('chave de acesso', () {
    test('aceita 44 dígitos', () {
      final codigo = extrair(chave);

      expect(codigo, isNotNull);
      expect(codigo!.tipo, TipoCodigoFiscal.chaveNfe);
      expect(codigo.valor, chave);
      expect(codigo.chaveAcesso, chave);
    });

    test('remove espaços e quebras de linha do código de barras', () {
      final codigo = extrair('${chave.substring(0, 22)}\n ${chave.substring(22)}');

      expect(codigo?.valor, chave);
    });

    test('rejeita quantidades diferentes de 44 dígitos', () {
      expect(extrair(chave.substring(1)), isNull);
      expect(extrair('${chave}9'), isNull);
    });

    test('rejeita texto que não é código fiscal', () {
      expect(extrair('produto qualquer'), isNull);
      expect(extrair(''), isNull);
    });
  });

  group('URL de NFC-e', () {
    test('aceita HTTPS oficial e extrai a chave do parâmetro p', () {
      final url = 'https://www.nfce.fazenda.sp.gov.br/qrcode?p=$chave|2|2|1|ABCDEF';
      final codigo = extrair(url);

      expect(codigo, isNotNull);
      expect(codigo!.tipo, TipoCodigoFiscal.urlNfce);
      expect(codigo.valor, url);
      expect(codigo.chaveAcesso, chave);
    });

    test('remove o fragmento da URL', () {
      final codigo = extrair('https://www.nfce.fazenda.sp.gov.br/qrcode?p=$chave#ignorado');

      expect(codigo?.valor, isNot(contains('#')));
    });

    test('extrai a chave presente no caminho', () {
      final codigo = extrair('https://www.nfce.fazenda.sp.gov.br/consulta/$chave');

      expect(codigo?.chaveAcesso, chave);
    });

    test('rejeita HTTP', () {
      expect(extrair('http://www.nfce.fazenda.sp.gov.br/qrcode?p=$chave'), isNull);
    });

    test('rejeita domínio que apenas contém .gov.br', () {
      expect(extrair('https://www.nfce.fazenda.sp.gov.br.evil.com/qrcode'), isNull);
    });

    test('rejeita domínio fora da lista permitida', () {
      expect(extrair('https://www.exemplo.com/qrcode'), isNull);
    });

    test('rejeita credenciais embutidas', () {
      expect(extrair('https://usuario:senha@www.nfce.fazenda.sp.gov.br/qrcode'), isNull);
    });

    test('rejeita porta não padrão', () {
      expect(extrair('https://www.nfce.fazenda.sp.gov.br:8443/qrcode'), isNull);
    });

    test('rejeita IP', () {
      expect(extrair('https://192.168.0.1/qrcode'), isNull);
    });

    test('rejeita caracteres de controle, inclusive percent-encoded', () {
      expect(extrair('https://www.nfce.fazenda.sp.gov.br/qrcode%00'), isNull);
      expect(extrair('https://www.nfce.fazenda.sp.gov.br/qr\ncode'), isNull);
    });

    test('aceita domínio customizado quando configurado', () {
      const custom = ExtrairCodigoFiscal(dominiosPermitidos: ['minhaempresa.com.br']);

      final codigo = custom('https://nfce.minhaempresa.com.br/qrcode?p=$chave');

      expect(codigo, isNotNull);
      expect(codigo!.chaveAcesso, chave);
    });
  });
}
