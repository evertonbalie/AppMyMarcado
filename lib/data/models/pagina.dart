import '../../core/utils/json_parsers.dart';

/// Uma página de resultados (`data` + `meta` da API).
class Pagina<T> {
  const Pagina({
    required this.itens,
    required this.page,
    required this.perPage,
    required this.total,
    required this.totalPages,
    this.meta = const {},
  });

  factory Pagina.fromJson(
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final itens = parseList(body['data'], fromJson);
    final meta = parseJsonMap(body['meta']) ?? const <String, dynamic>{};
    return Pagina(
      itens: itens,
      page: parseInt(meta['page'], fallback: 1),
      perPage: parseInt(meta['per_page'], fallback: itens.length),
      total: parseInt(meta['total'], fallback: itens.length),
      totalPages: parseInt(meta['total_pages'], fallback: 1),
      meta: meta,
    );
  }

  final List<T> itens;
  final int page;
  final int perPage;
  final int total;
  final int totalPages;

  /// Metadados extras (ex.: `pendentes`, `resumo`).
  final Map<String, dynamic> meta;

  bool get temMais => page < totalPages;
}
