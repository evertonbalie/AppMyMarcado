import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_formatters.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/common.dart';
import '../../../../data/models/nota_recebida.dart';
import '../../../notas/notas_recebidas_screen.dart';
import '../../domain/entities/codigo_fiscal.dart';
import '../providers/nota_fiscal_providers.dart';
import 'nota_detalhe_screen.dart';

/// Envia a nota lida para a API e mostra o resultado.
///
/// - Nota nova: entra na fila e será importada no PC (importar.php).
/// - Nota já importada: mostra os itens.
class ResultadoNotaScreen extends ConsumerWidget {
  const ResultadoNotaScreen({super.key, required this.codigo});

  final CodigoFiscal codigo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final envio = ref.watch(notaEnvioProvider(codigo));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nota fiscal'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Ler outra nota',
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: envio.when(
          loading: () => const _Enviando(),
          error: (error, _) =>
              AppErrorView(error: error, onRetry: () => ref.invalidate(notaEnvioProvider(codigo))),
          data: (nota) {
            if (nota.status == StatusNota.importada) {
              return NotaDetalheView(
                chave: nota.chave,
                cabecalho: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _StatusCard(nota: nota),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _StatusCard(nota: nota),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Ler outra nota'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(builder: (_) => const NotasRecebidasScreen()),
                  ),
                  icon: const Icon(Icons.list_alt_rounded),
                  label: const Text('Ver notas enviadas'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Enviando extends StatelessWidget {
  const _Enviando();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Enviando a nota para o sistema...'),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.nota});

  final NotaRecebida nota;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (icone, cor, titulo, texto) = switch (nota.status) {
      StatusNota.importada => (
        Icons.check_circle_rounded,
        const Color(0xFF2E7D32),
        'Nota já importada',
        'Os itens desta nota já estão no sistema.',
      ),
      StatusNota.erro => (
        Icons.error_rounded,
        theme.colorScheme.error,
        'Erro na importação',
        nota.mensagem ?? 'A importação desta nota falhou. Veja no PC.',
      ),
      StatusNota.processando => (
        Icons.sync_rounded,
        const Color(0xFF1565C0),
        'Importação em andamento',
        'O computador está importando esta nota agora.',
      ),
      StatusNota.pendente => (
        Icons.cloud_done_rounded,
        const Color(0xFF00875A),
        nota.jaRecebida ? 'Esta nota já tinha sido enviada' : 'Nota enviada!',
        'Ela será importada no computador quando o importar.php for executado. '
            'Depois disso os itens aparecem aqui no app.',
      ),
    };

    return AppCard(
      margin: EdgeInsets.zero,
      color: cor.withValues(alpha: 0.08),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: cor, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titulo,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(texto, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Etiqueta(nota.tipoRotulo, cor: theme.colorScheme.primary),
              Etiqueta(nota.status.rotulo, cor: cor),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            AppFormatters.chave(nota.chave),
            style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}
