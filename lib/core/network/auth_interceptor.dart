import 'package:dio/dio.dart';

/// Injeta a chave da API (header X-API-Key) em todas as requisições.
///
/// A chave nunca é colocada em logs.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._apiKey);

  final String _apiKey;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept'] = 'application/json';
    if (_apiKey.isNotEmpty) {
      options.headers['X-API-Key'] = _apiKey;
    }
    handler.next(options);
  }
}
