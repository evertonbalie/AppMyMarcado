import 'package:app_my_marcado/core/config/api_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiUrl.normalizar', () {
    test('remove barras finais e /v1/health colado por engano', () {
      expect(
        ApiUrl.normalizar(' http://192.168.0.10/My_mercado/api/ '),
        'http://192.168.0.10/My_mercado/api',
      );
      expect(ApiUrl.normalizar('http://192.168.0.10/api/v1/health'), 'http://192.168.0.10/api');
      expect(ApiUrl.normalizar('http://192.168.0.10/api/v1'), 'http://192.168.0.10/api');
    });

    test('acrescenta http:// quando falta o esquema', () {
      expect(ApiUrl.normalizar('192.168.0.10/api'), 'http://192.168.0.10/api');
    });
  });

  group('ApiUrl.validar', () {
    test('aceita HTTPS em qualquer endereço', () {
      expect(ApiUrl.validar('https://api.exemplo.com.br/api'), isNull);
    });

    test('aceita HTTP na rede local', () {
      for (final url in [
        'http://localhost/api',
        'http://127.0.0.1:8000/api',
        'http://10.0.2.2/api',
        'http://192.168.1.50/My_mercado/api',
        'http://172.20.0.5/api',
        'http://my_mercado.test/api',
        'http://pc-casa.local/api',
      ]) {
        expect(ApiUrl.validar(url), isNull, reason: url);
      }
    });

    test('recusa HTTP na internet, IP público, credenciais e vazio', () {
      for (final url in [
        'http://api.exemplo.com.br/api',
        'http://8.8.8.8/api',
        'http://172.32.0.1/api',
        'https://usuario:senha@api.exemplo.com.br',
        'ftp://192.168.0.10',
        '',
      ]) {
        expect(ApiUrl.validar(url), isNotNull, reason: url);
      }
    });
  });
}
