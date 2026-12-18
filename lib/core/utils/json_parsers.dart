/// Utilitários tolerantes para JSONs de APIs de terceiros.
///
/// Backends de nota fiscal variam bastante: valores podem vir como número,
/// string com vírgula ou string com "R$". Estes helpers normalizam tudo.
double parseDouble(dynamic value, {double fallback = 0}) {
  if (value == null) {
    return fallback;
  }

  if (value is num) {
    return value.toDouble();
  }

  if (value is String) {
    var normalized = value.trim().replaceAll(RegExp(r'[^0-9,.\-]'), '');

    if (normalized.isEmpty || normalized == '-' || normalized == '.' || normalized == ',') {
      return fallback;
    }

    if (normalized.contains(',')) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    }

    return double.tryParse(normalized) ?? fallback;
  }

  return fallback;
}

String parseString(dynamic value, {String fallback = ''}) {
  if (value == null) {
    return fallback;
  }

  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  return value.toString();
}

Map<String, dynamic>? parseJsonMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }

  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }

  return null;
}

DateTime? parseDate(dynamic value) {
  if (value is DateTime) {
    return value.toLocal();
  }

  if (value is int) {
    // Aceita epoch em segundos ou milissegundos.
    final millis = value.abs() > 100000000000 ? value : value * 1000;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal();
  }

  if (value is String) {
    final text = value.trim();
    if (text.isEmpty) {
      return null;
    }

    final iso = DateTime.tryParse(text);
    if (iso != null) {
      return iso.toLocal();
    }

    final brazilian = RegExp(
      r'^(\d{2})/(\d{2})/(\d{4})(?:\s+(\d{2}):(\d{2})(?::(\d{2}))?)?$',
    ).firstMatch(text);

    if (brazilian != null) {
      return DateTime(
        int.parse(brazilian.group(3)!),
        int.parse(brazilian.group(2)!),
        int.parse(brazilian.group(1)!),
        int.tryParse(brazilian.group(4) ?? '') ?? 0,
        int.tryParse(brazilian.group(5) ?? '') ?? 0,
        int.tryParse(brazilian.group(6) ?? '') ?? 0,
      );
    }
  }

  return null;
}

/// Número ou `null` quando o valor não existe.
double? parseNullableDouble(dynamic value) {
  if (value == null || (value is String && value.trim().isEmpty)) {
    return null;
  }
  final parsed = parseDouble(value, fallback: double.nan);
  return parsed.isNaN ? null : parsed;
}

int parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim()) ?? fallback;
  }
  return fallback;
}

int? parseNullableInt(dynamic value) {
  if (value == null) {
    return null;
  }
  final parsed = parseInt(value, fallback: -1 << 31);
  return parsed == -1 << 31 ? null : parsed;
}

bool parseBool(dynamic value, {bool fallback = false}) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final text = value.trim().toLowerCase();
    if (text == '1' || text == 'true' || text == 'sim') {
      return true;
    }
    if (text == '0' || text == 'false' || text == 'nao' || text == 'não') {
      return false;
    }
  }
  return fallback;
}

String? parseNullableString(dynamic value) {
  final text = parseString(value);
  return text.isEmpty ? null : text;
}

/// Lista de objetos JSON convertidos por [fromJson]. Itens inválidos são ignorados.
List<T> parseList<T>(dynamic value, T Function(Map<String, dynamic> json) fromJson) {
  if (value is! List) {
    return const [];
  }
  final result = <T>[];
  for (final item in value) {
    final map = parseJsonMap(item);
    if (map != null) {
      result.add(fromJson(map));
    }
  }
  return List.unmodifiable(result);
}
