import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/utils/json_parsers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list_view.dart';
import '../../data/models/compra.dart';
import '../../data/providers.dart';
import '../produtos/produto_detalhe_screen.dart';

/// Relatório de precificação: venda x custo, margem e valor do estoque.
class RelatorioScreen extends ConsumerStatefulWidget {
  const RelatorioScreen({super.key});

  @override
  ConsumerState<RelatorioScreen> createState() => _RelatorioScreenState();
}

class _RelatorioScreenState extends ConsumerState<RelatorioScreen> {
  String _busca = '';
  bool _comEstoque = true;

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(mercadoApiProvider);
    final versao = ref.watch(dadosVersaoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Relatório de produtos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: CampoBusca(
              hint: 'Filtrar produto',
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Só com estoque'),
                  selected: _comEstoque,
                  onSelected: (v) => setState(() => _comEstoque = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: PagedListView<RelatorioItem>(
              key: ValueKey('$_busca|$_comEstoque|$versao|${identityHashCode(api)}'),
              fetch: (page) =>
                  api.relatorioProdutos(busca: _busca, comEstoque: _comEstoque, page: page),
              headerBuilder: (context, primeira) =>
                  _ResumoEstoque(meta: primeira.meta, total: primeira.total),
              itemBuilder: (context, item, _) => _ItemRelatorio(item: item),
              vazio: const EmptyView(
                icon: Icons.analytics_outlined,
                titulo: 'Nenhum produto no relatório',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumoEstoque extends StatelessWidget {
  const _ResumoEstoque({required this.meta, required this.total});

  final Map<String, dynamic> meta;
  final int total;

  @override
  Widget build(BuildContext context) {
    final resumo = parseJsonMap(meta['resumo']) ?? const {};
    final venda = parseDouble(resumo['valor_estoque_venda']);
    final custo = parseDouble(resumo['valor_estoque_custo']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: StatTile(
                  rotulo: 'Estoque a preço de venda',
                  valor: AppFormatters.moeda(venda),
                  icon: Icons.sell_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  rotulo: 'Estoque a preço de custo',
                  valor: AppFormatters.moeda(custo),
                  icon: Icons.shopping_bag_rounded,
                  cor: const Color(0xFF1565C0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatTile(
            rotulo: 'Lucro potencial do estoque',
            valor: AppFormatters.moeda(venda - custo),
            icon: Icons.trending_up_rounded,
            cor: venda - custo < 0 ? Theme.of(context).colorScheme.error : const Color(0xFF2E7D32),
          ),
          const SizedBox(height: 10),
          Text('$total produtos', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ItemRelatorio extends StatelessWidget {
  const _ItemRelatorio({required this.item});

  final RelatorioItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final margem = item.margemPercentual;
    final corMargem = margem == null
        ? theme.colorScheme.onSurfaceVariant
        : margem < 0
        ? theme.colorScheme.error
        : margem < 15
        ? const Color(0xFFE65100)
        : const Color(0xFF2E7D32);

    return AppCard(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => ProdutoDetalheScreen(produtoId: item.id))),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Etiqueta(
                margem == null ? 'Sem custo' : AppFormatters.percentual(margem),
                cor: corMargem,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Valor(
                'Venda',
                item.precoVenda > 0 ? AppFormatters.moeda(item.precoVenda) : 'Sem preço',
              ),
              _Valor('Custo', AppFormatters.moedaOuTraco(item.valorCompra)),
              _Valor('Lucro un.', AppFormatters.moedaOuTraco(item.lucroUnitario)),
              _Valor('Estoque', AppFormatters.quantidade(item.estoqueTotal)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Valor extends StatelessWidget {
  const _Valor(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          Text(valor, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
