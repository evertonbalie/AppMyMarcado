import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import '../config/api_settings.dart';
import '../config/app_config.dart';
import '../errors/app_exception.dart';
import 'auth_interceptor.dart';
import 'certificate_pinning.dart';
import 'safe_log_interceptor.dart';

/// Cliente HTTP da API My_mercado.
///
/// Responsabilidades:
/// - aceitar HTTPS em qualquer host e HTTP só na rede local ([ApiUrl]);
/// - aplicar timeouts;
/// - enviar a chave no header X-API-Key;
/// - habilitar Certificate Pinning (quando configurado);
/// - logar apenas metadados em modo debug;
/// - traduzir [DioException] para [AppException].
class ApiClient {
  ApiClient({required ApiSettings settings, Dio? dio}) : _dio = dio ?? Dio() {
    final erro = ApiUrl.validar(settings.baseUrl);
    if (erro != null) {
      throw StateError(erro);
    }

    _dio.options = BaseOptions(
      baseUrl: settings.baseUrl,
      connectTimeout: AppConfig.connectTimeout,
      sendTimeout: AppConfig.sendTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      responseType: ResponseType.json,
      headers: const {'Accept': 'application/json'},
    );

    _dio.httpClientAdapter = IOHttpClientAdapter();
    CertificatePinning.configure(_dio);

    _dio.interceptors.add(AuthInterceptor(settings.apiKey));

    // Logs de rede existem apenas em debug e nunca expõem corpo/token.
    if (kDebugMode) {
      _dio.interceptors.add(const SafeLogInterceptor());
    }
  }

  final Dio _dio;

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) {
    return _run(() => _dio.get<T>(path, queryParameters: _limpar(queryParameters)));
  }

  Future<Response<T>> post<T>(String path, {Object? data, Map<String, dynamic>? queryParameters}) {
    return _run(() => _dio.post<T>(path, data: data, queryParameters: _limpar(queryParameters)));
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) {
    return _run(() => _dio.patch<T>(path, data: data));
  }

  Future<Response<T>> delete<T>(String path) {
    return _run(() => _dio.delete<T>(path));
  }

  void close() => _dio.close(force: true);

  Future<Response<T>> _run<T>(Future<Response<T>> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw AppException.fromDio(error);
    }
  }

  /// Remove parâmetros nulos ou vazios da query string.
  static Map<String, dynamic>? _limpar(Map<String, dynamic>? query) {
    if (query == null) {
      return null;
    }
    return Map.fromEntries(
      query.entries.where((e) => e.value != null && '${e.value}'.trim().isNotEmpty),
    );
  }
}
