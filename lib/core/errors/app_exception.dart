import 'package:dio/dio.dart';

/// Tipos de falha que a aplicação sabe traduzir para o usuário.
enum AppExceptionType {
  network,
  timeout,
  notFound,
  unauthorized,
  invalidData,
  conflict,
  invalidResponse,
  rateLimited,
  server,
  certificate,
  cancelled,
  unknown,
}

/// Exceção de domínio/aplicação.
///
/// A mensagem exibida ao usuário é sempre amigável. Quando a API devolve
/// `{"error": {"message", "details"}}`, essa mensagem (em português) é
/// aproveitada. Detalhes técnicos ficam apenas em [debugMessage].
class AppException implements Exception {
  const AppException(
    this.type, {
    this.debugMessage,
    this.cause,
    this.serverMessage,
    this.details = const {},
  });

  final AppExceptionType type;
  final String? debugMessage;
  final Object? cause;

  /// `error.message` devolvido pela API.
  final String? serverMessage;

  /// `error.details` devolvido pela API (campo → mensagem).
  final Map<String, String> details;

  /// Converte erros do Dio em erros de aplicação já categorizados.
  factory AppException.fromDio(DioException error) {
    final statusCode = error.response?.statusCode ?? -1;

    if (error.type == DioExceptionType.badResponse) {
      final (message, details) = _lerErroDaApi(error.response?.data);

      AppException build(AppExceptionType type) => AppException(
        type,
        debugMessage: 'HTTP $statusCode',
        cause: error,
        serverMessage: message,
        details: details,
      );

      return switch (statusCode) {
        400 || 422 => build(AppExceptionType.invalidData),
        401 || 403 => build(AppExceptionType.unauthorized),
        404 => build(AppExceptionType.notFound),
        409 => build(AppExceptionType.conflict),
        429 => build(AppExceptionType.rateLimited),
        >= 500 => build(AppExceptionType.server),
        _ => build(AppExceptionType.unknown),
      };
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => AppException(
        AppExceptionType.timeout,
        debugMessage: error.message,
        cause: error,
      ),
      DioExceptionType.connectionError => AppException(
        AppExceptionType.network,
        debugMessage: error.message,
        cause: error,
      ),
      DioExceptionType.badCertificate => AppException(
        AppExceptionType.certificate,
        debugMessage: error.message,
        cause: error,
      ),
      DioExceptionType.cancel => AppException(
        AppExceptionType.cancelled,
        debugMessage: error.message,
        cause: error,
      ),
      DioExceptionType.badResponse || DioExceptionType.unknown => AppException(
        AppExceptionType.network,
        debugMessage: error.message,
        cause: error,
      ),
    };
  }

  static (String?, Map<String, String>) _lerErroDaApi(Object? body) {
    if (body is! Map) {
      return (null, const {});
    }
    final erro = body['error'];
    if (erro is! Map) {
      return (null, const {});
    }

    final message = erro['message'];
    final detailsRaw = erro['details'];
    final details = <String, String>{};
    if (detailsRaw is Map) {
      detailsRaw.forEach((key, value) {
        if (value is List) {
          details['$key'] = value.join(' ');
        } else if (value != null) {
          details['$key'] = '$value';
        }
      });
    }

    return (message is String && message.trim().isNotEmpty ? message : null, details);
  }

  /// Mensagem segura para ser exibida na interface.
  String get userMessage {
    final detalhes = details.values.where((v) => v.trim().isNotEmpty).toList();

    return switch (type) {
      AppExceptionType.network =>
        'Não foi possível falar com a API. Confira se o servidor está ligado '
            'e se o celular está na mesma rede (Wi-Fi).',
      AppExceptionType.timeout => 'O servidor demorou para responder. Tente novamente.',
      AppExceptionType.notFound => serverMessage ?? 'Registro não encontrado.',
      AppExceptionType.unauthorized when debugMessage == 'HTTP 403' =>
        '${serverMessage ?? 'Sem permissão para esta operação.'} '
            'Use um token com permissão de leitura e escrita.',
      AppExceptionType.unauthorized =>
        'A chave da API não foi aceita. Confira em Mais › Configurações.',
      AppExceptionType.invalidData =>
        detalhes.isNotEmpty
            ? detalhes.join('\n')
            : (serverMessage ?? 'Dados inválidos. Confira os campos.'),
      AppExceptionType.conflict => serverMessage ?? 'Operação não permitida no estado atual.',
      AppExceptionType.invalidResponse =>
        'Recebemos uma resposta inesperada do servidor. Tente novamente.',
      AppExceptionType.rateLimited =>
        'Muitas requisições em pouco tempo. Aguarde alguns instantes.',
      AppExceptionType.server =>
        serverMessage ?? 'O servidor teve um problema. Tente novamente em instantes.',
      AppExceptionType.certificate =>
        'Não foi possível estabelecer uma conexão segura com o servidor.',
      AppExceptionType.cancelled => 'A operação foi cancelada.',
      AppExceptionType.unknown => serverMessage ?? 'Algo deu errado. Tente novamente.',
    };
  }

  /// Mensagem amigável para qualquer erro.
  static String mensagemDe(Object? error) {
    if (error is AppException) {
      return error.userMessage;
    }
    return 'Algo deu errado. Tente novamente.';
  }

  @override
  String toString() {
    final info = debugMessage == null ? '' : ': $debugMessage';
    return 'AppException(${type.name}$info)';
  }
}
