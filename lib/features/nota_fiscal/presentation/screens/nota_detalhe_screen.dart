import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/nota_fiscal.dart';
import '../providers/nota_fiscal_providers.dart';
import '../widgets/nota_resumo_card.dart';
import '../widgets/produto_tile.dart';
import '../widgets/resultado_skeleton.dart';

/// Tela com a nota completa (itens, total e link da SEFA).
class NotaDetalheScreen extends StatelessWidget {
  const NotaDetalheScreen({super.key, required this.chave});

  final String chave;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nota fiscal')),
      body: SafeArea(top: false, child: NotaDetalheView(chave: chave)),
    );
  }
}

/// Conteúdo da nota. Pode receber um [cabecalho] (ex.: status do envio).
class NotaDetalheView extends ConsumerWidget {
  const NotaDetalheView({super.key, required this.chave, this.cabecalho});

  final String chave;
  final Widget? cabecalho;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(notaDetalheProvider(chave))
        .when(
          loading: () => const ResultadoSkeleton(),
          error: (error, _) =>
              AppErrorView(error: error, onRetry: () => ref.invalidate(notaDetalheProvider(chave))),
          data: (nota) => RefreshIndicator(
            onRefresh: () => ref.refresh(notaDetalheProvider(chave).future),
            child: _NotaContent(nota: nota, cabecalho: cabecalho),
          ),
        );
  }
}

class _NotaContent extends StatelessWidget {
  const _NotaContent({required this.nota, this.cabecalho});

  final NotaFiscal nota;
  final Widget? cabecalho;

  Future<void> _abrirSefa(BuildContext context) async {
    final uri = Uri.tryParse(nota.urlConsulta ?? '');
    final ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      mostrarMensagem(context, 'Não foi possível abrir o site da SEFA.', erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        ?cabecalho,
        NotaResumoCard(nota: nota),
        if (nota.urlConsulta != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _abrirSefa(context),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Consultar no site da SEFA'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              'Itens da nota',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Text(
              '${nota.quantidadeItens} ${nota.quantidadeItens == 1 ? 'produto' : 'produtos'}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (nota.produtos.isEmpty)
          const EmptyView(
            icon: Icons.receipt_long_outlined,
            titulo: 'Nenhum item detalhado',
            mensagem: 'A nota existe, mas a API não retornou os produtos.',
          )
        else
          for (final (index, produto) in nota.produtos.indexed)
            ProdutoTile(produto: produto, index: index),
      ],
    );
  }
}
