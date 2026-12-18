import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/app_error_view.dart';
import '../../core/widgets/common.dart';
import '../../data/models/produto.dart';
import '../../data/providers.dart';
import 'produto_detalhe_screen.dart';
import 'produtos_widgets.dart';

final vencendoProvider = FutureProvider.autoDispose.family<List<LoteVencendo>, int>((ref, dias) {
  ref.watch(dadosVersaoProvider);
  return ref.watch(mercadoApiProvider).vencendo(dias: dias);
});

/// Lotes vencidos e que vencem nos próximos dias.
class VencendoScreen extends ConsumerStatefulWidget {
  const VencendoScreen({super.key});

  @override
  ConsumerState<VencendoScreen> createState() => _VencendoScreenState();
}

class _VencendoScreenState extends ConsumerState<VencendoScreen> {
  int _dias = 30;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(vencendoProvider(_dias));

    return Scaffold(
      appBar: AppBar(title: const Text('Validade dos produtos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 dias')),
                ButtonSegment(value: 30, label: Text('30 dias')),
                ButtonSegment(value: 60, label: Text('60 dias')),
                ButtonSegment(value: 90, label: Text('90 dias')),
              ],
              selected: {_dias},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _dias = v.first),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AppErrorView(
                error: error,
                onRetry: () => ref.invalidate(vencendoProvider(_dias)),
              ),
              data: (lotes) {
                final vencidos = lotes.where((l) => l.diasParaVencer < 0).length;
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(vencendoProvider(_dias).future),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      if (lotes.isEmpty)
                        EmptyView(
                          icon: Icons.verified_rounded,
                          titulo: 'Tudo em dia!',
                          mensagem: 'Nenhum lote vence nos próximos $_dias dias.',
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, left: 4),
                          child: Text(
                            '${lotes.length} lotes • $vencidos vencidos',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      for (final lote in lotes) _LoteVencendoTile(lote: lote),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoteVencendoTile extends StatelessWidget {
  const _LoteVencendoTile({required this.lote});

  final LoteVencendo lote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cor = lote.situacao.cor;
    return AppCard(
      onTap: lote.produtoId == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProdutoDetalheScreen(produtoId: lote.produtoId!),
              ),
            ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 48,
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lote.nomeProduto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${textoPrazo(lote.diasParaVencer)}'
                  '${lote.validade == null ? '' : ' • ${AppFormatters.data(lote.validade!)}'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.quantidade(lote.quantidade),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text('unidades', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
