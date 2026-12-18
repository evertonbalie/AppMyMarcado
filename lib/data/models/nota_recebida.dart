import '../../core/utils/json_parsers.dart';

/// Status da chave na fila de importação.
enum StatusNota {
  pendente('pendente', 'Pendente'),
  processando('processando', 'Processando'),
  importada('importada', 'Importada'),
  erro('erro', 'Erro');

  const StatusNota(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  static StatusNota fromApi(dynamic value) {
    final text = parseString(value);
    return StatusNota.values.firstWhere(
      (s) => s.valorApi == text,
      orElse: () => StatusNota.pendente,
    );
  }
}

/// Chave de NF-e/NFC-e enviada pelo app (`/v1/notas/recebidas`).
class NotaRecebida {
  const NotaRecebida({
    required this.id,
    required this.chave,
    required this.tipo,
    required this.status,
    required this.origem,
    required this.mensagem,
    required this.recebidaEm,
    required this.processadaEm,
    required this.jaRecebida,
  });

  factory NotaRecebida.fromJson(Map<String, dynamic> json) {
    return NotaRecebida(
      id: parseInt(json['id']),
      chave: parseString(json['chave']),
      tipo: parseString(json['tipo'], fallback: 'desconhecido'),
      status: StatusNota.fromApi(json['status']),
      origem: parseNullableString(json['origem']),
      mensagem: parseNullableString(json['mensagem']),
      recebidaEm: parseDate(json['recebida_em']),
      processadaEm: parseDate(json['processada_em']),
      jaRecebida: parseBool(json['ja_recebida']),
    );
  }

  final int id;
  final String chave;

  /// nfe, nfce ou desconhecido.
  final String tipo;
  final StatusNota status;
  final String? origem;
  final String? mensagem;
  final DateTime? recebidaEm;
  final DateTime? processadaEm;

  /// Só vem no POST: a chave já estava na fila.
  final bool jaRecebida;

  String get tipoRotulo => switch (tipo) {
    'nfe' => 'NF-e',
    'nfce' => 'NFC-e',
    _ => 'Desconhecido',
  };
}
