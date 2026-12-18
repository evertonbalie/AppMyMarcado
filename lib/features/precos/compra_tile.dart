import 'package:flutter/material.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/compra.dart';
import '../nota_fiscal/presentation/screens/nota_detalhe_screen.dart';
import '../produtos/produto_detalhe_screen.dart';

/// Item de compra: produto, preço pago, local e data.
class CompraTile extends StatelessWidget {
  const CompraTile({super.key, required this.compra});

  final Compra compra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final qtd = compra.quantidade;

    return AppCard(
      onTap: () => abrirSheet<void>(context, _CompraDetalhe(compra: compra)),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  compra.produto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.storefront_rounded, size: 14, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${compra.local ?? 'Local não informado'}'
                        '${compra.data == null ? '' : ' • ${AppFormatters.data(compra.data!)}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.moeda(compra.preco),
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (qtd != null)
                Text(
                  '${AppFormatters.quantidade(qtd)} ${compra.unidade ?? 'un'}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompraDetalhe extends StatelessWidget {
  const _CompraDetalhe({required this.compra});

  final Compra compra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget linha(String rotulo, String? valor) {
      if (valor == null || valor.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                rotulo,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Text(
                valor,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            compra.produto,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          linha('Preço pago', AppFormatters.moeda(compra.preco)),
          linha(
            'Quantidade',
            compra.quantidade == null
                ? null
                : '${AppFormatters.quantidade(compra.quantidade!)} ${compra.unidade ?? ''}',
          ),
          linha(
            'Total do item',
            compra.valorTotal == null ? null : AppFormatters.moeda(compra.valorTotal!),
          ),
          linha(
            'Preço de venda',
            compra.precoVendaAtual == null ? null : AppFormatters.moeda(compra.precoVendaAtual!),
          ),
          linha('Local', compra.local),
          linha(
            'Emissão',
            compra.dataEmissao == null ? null : AppFormatters.dataHora(compra.dataEmissao!),
          ),
          linha('Nota nº', compra.numeroNota),
          linha('Código de barras', compra.codigoBarras),
          const SizedBox(height: 16),
          if (compra.chave != null)
            FilledButton.icon(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute<void>(builder: (_) => NotaDetalheScreen(chave: compra.chave!)),
                );
              },
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Ver nota completa'),
            ),
          if (compra.produtoId != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProdutoDetalheScreen(produtoId: compra.produtoId!),
                  ),
                );
              },
              icon: const Icon(Icons.inventory_2_rounded),
              label: const Text('Ver produto no estoque'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
          ],
        ],
      ),
    );
  }
}
