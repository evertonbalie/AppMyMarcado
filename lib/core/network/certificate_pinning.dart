import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../config/app_config.dart';

/// Estrutura de Certificate Pinning do Dio.
///
/// A validação padrão da cadeia de certificados continua ativa. Além dela,
/// o callback [IOHttpClientAdapter.validateCertificate] confere o SHA-256 do
/// certificado leaf (DER) contra os pins configurados em [AppConfig].
///
/// Como habilitar:
/// 1. Extraia o SHA-256 em Base64 do certificado DER do servidor.
/// 2. Rode o app com:
///    --dart-define=ENABLE_CERT_PINNING=true
///    --dart-define=PINNED_HOSTS=api.suaempresa.com.br
///    --dart-define=PINNED_CERT_SHA256=`<pin-atual>,<pin-de-backup>`
///
/// Em caso de configuração incompleta, a aplicação falha fechada (StateError)
/// em vez de seguir sem pinning.
abstract final class CertificatePinning {
  static void configure(Dio dio) {
    if (!AppConfig.certificatePinningEnabled) {
      return;
    }

    final pins = AppConfig.pinnedCertificateSha256;
    final hosts = AppConfig.pinnedHosts;

    if (pins.isEmpty || hosts.isEmpty) {
      throw StateError(
        'Certificate Pinning habilitado sem PINNED_HOSTS ou '
        'PINNED_CERT_SHA256.',
      );
    }

    final adapter = dio.httpClientAdapter;
    if (adapter is! IOHttpClientAdapter) {
      throw StateError('Certificate Pinning requer o IOHttpClientAdapter (Android/iOS).');
    }

    adapter.validateCertificate = (certificate, host, port) {
      if (certificate == null || !hosts.contains(host)) {
        return false;
      }

      final fingerprint = base64.encode(sha256.convert(certificate.der).bytes);

      return pins.any((pin) => _constantTimeEquals(pin, fingerprint));
    };
  }

  /// Comparação em tempo constante para não vazar informação por timing.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }

    var difference = 0;
    for (var index = 0; index < a.length; index++) {
      difference |= a.codeUnitAt(index) ^ b.codeUnitAt(index);
    }
    return difference == 0;
  }
}
