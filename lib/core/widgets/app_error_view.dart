import 'package:flutter/material.dart';

import '../errors/app_exception.dart';

/// Estado de erro amigável, com ação de tentar novamente.
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.error, required this.onRetry, this.compact = false});

  final Object? error;
  final VoidCallback onRetry;

  /// Versão menor, para usar dentro de cartões e listas.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final appError = error is AppException ? error as AppException : null;
    final message = AppException.mensagemDe(error);

    final (icon, title) = switch (appError?.type) {
      AppExceptionType.network => (Icons.wifi_off_rounded, 'Sem conexão com a API'),
      AppExceptionType.timeout => (Icons.hourglass_empty_rounded, 'Demorou demais'),
      AppExceptionType.notFound => (Icons.search_off_rounded, 'Não encontrado'),
      AppExceptionType.unauthorized => (Icons.lock_outline_rounded, 'Chave não aceita'),
      AppExceptionType.invalidData => (Icons.rule_rounded, 'Dados inválidos'),
      AppExceptionType.conflict => (Icons.block_rounded, 'Não permitido'),
      AppExceptionType.invalidResponse => (Icons.sync_problem_rounded, 'Resposta inesperada'),
      AppExceptionType.rateLimited => (Icons.speed_rounded, 'Aguarde um instante'),
      AppExceptionType.server => (Icons.cloud_off_rounded, 'Erro no servidor'),
      AppExceptionType.certificate => (Icons.security_rounded, 'Conexão não segura'),
      AppExceptionType.cancelled => (Icons.cancel_outlined, 'Cancelado'),
      _ => (Icons.error_outline_rounded, 'Algo deu errado'),
    };

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 56 : 88,
          height: compact ? 56 : 88,
          decoration: BoxDecoration(color: scheme.errorContainer, shape: BoxShape.circle),
          child: Icon(icon, color: scheme.onErrorContainer, size: compact ? 28 : 40),
        ),
        SizedBox(height: compact ? 12 : 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: (compact ? theme.textTheme.titleMedium : theme.textTheme.titleLarge)?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
        ),
        SizedBox(height: compact ? 16 : 28),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Tentar novamente'),
        ),
      ],
    );

    if (compact) {
      return Padding(padding: const EdgeInsets.all(20), child: content);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(padding: const EdgeInsets.all(32), child: content),
            ),
          ),
        );
      },
    );
  }
}
