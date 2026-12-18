import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Log de rede seguro, adicionado somente em modo debug.
///
/// Nunca imprime headers, tokens, corpo da requisição ou dados da nota fiscal.
/// A query string também é removida, pois pode conter a chave de acesso.
class SafeLogInterceptor extends Interceptor {
  const SafeLogInterceptor();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[HTTP] -> ${options.method} ${_safeRoute(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    debugPrint(
      '[HTTP] <- ${response.statusCode} '
      '${response.requestOptions.method} '
      '${_safeRoute(response.requestOptions.uri)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[HTTP] !! ${err.type.name} '
      '${err.response?.statusCode ?? '-'} '
      '${err.requestOptions.method} '
      '${_safeRoute(err.requestOptions.uri)}',
    );
    handler.next(err);
  }

  String _safeRoute(Uri uri) {
    return '${uri.scheme}://${uri.host}${uri.path}';
  }
}
