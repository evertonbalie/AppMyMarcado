import 'package:intl/intl.dart';

import 'json_parsers.dart';

/// Formatação centralizada de moeda, data e quantidade em pt-BR.
abstract final class AppFormatters {
  static final NumberFormat _currency = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

  static final DateFormat _dateTime = DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR');
  static final DateFormat _date = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final DateFormat _shortDate = DateFormat('dd/MM/yy', 'pt_BR');
  static final DateFormat _time = DateFormat('HH:mm', 'pt_BR');
  static final DateFormat _weekday = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');
  static final DateFormat _api = DateFormat('yyyy-MM-dd');

  static final NumberFormat _quantity = NumberFormat.decimalPattern('pt_BR');
  static final NumberFormat _percent = NumberFormat('#,##0.0', 'pt_BR');

  static String moeda(double value) => _currency.format(value);

  static String moedaOuTraco(double? value) => value == null ? '—' : _currency.format(value);

  static String dataHora(DateTime value) => _dateTime.format(value.toLocal());

  static String data(DateTime value) => _date.format(value.toLocal());

  static String dataCurta(DateTime value) => _shortDate.format(value.toLocal());

  static String hora(DateTime value) => _time.format(value.toLocal());

  static String diaPorExtenso(DateTime value) => _weekday.format(value);

  /// Data no formato aceito pela API (AAAA-MM-DD).
  static String dataApi(DateTime value) => _api.format(value);

  static String quantidade(double value) => _quantity.format(value);

  static String percentual(double value) => '${_percent.format(value)}%';

  /// Converte o texto digitado ("3,49", "R$ 1.234,50") em número.
  static double? lerNumero(String text) => parseNullableDouble(text);

  /// Valor para preencher um campo de texto ("3,49").
  static String numeroParaCampo(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
  }

  /// Agrupa a chave de acesso de 4 em 4 dígitos.
  static String chave(String chave) {
    final buffer = StringBuffer();
    for (var i = 0; i < chave.length; i += 4) {
      if (i > 0) {
        buffer.write(' ');
      }
      buffer.write(chave.substring(i, i + 4 > chave.length ? chave.length : i + 4));
    }
    return buffer.toString();
  }
}
