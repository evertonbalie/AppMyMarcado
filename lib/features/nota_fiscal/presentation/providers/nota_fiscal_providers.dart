import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/models/nota_recebida.dart';
import '../../../../data/providers.dart';
import '../../data/models/nota_fiscal_model.dart';
import '../../domain/entities/codigo_fiscal.dart';
import '../../domain/entities/nota_fiscal.dart';
import '../../domain/usecases/extrair_codigo_fiscal.dart';

final extrairCodigoFiscalProvider = Provider<ExtrairCodigoFiscal>(
  (ref) => const ExtrairCodigoFiscal(),
);

/// Envia a chave lida para a fila de importação (`POST /v1/notas`).
///
/// A chave de 44 dígitos é enviada quando foi possível extraí-la; senão
/// vai a URL do QR Code, e a API extrai a chave do parâmetro `p`.
final notaEnvioProvider = FutureProvider.autoDispose.family<NotaRecebida, CodigoFiscal>((
  ref,
  codigo,
) {
  final api = ref.watch(mercadoApiProvider);
  return api.enviarNota(
    chave: codigo.chaveAcesso,
    url: codigo.chaveAcesso == null ? codigo.valor : null,
  );
});

/// Itens de uma nota já importada (`GET /v1/notas/{chave}`).
final notaDetalheProvider = FutureProvider.autoDispose.family<NotaFiscal, String>((
  ref,
  chave,
) async {
  final json = await ref.watch(mercadoApiProvider).notaCompleta(chave);
  return NotaFiscalModel.fromJson(json).toEntity();
});
