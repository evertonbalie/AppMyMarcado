import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list_view.dart';
import '../../data/models/compra.dart';
import '../../data/providers.dart';
import 'compra_tile.dart';
import 'pesquisa_preco_screen.dart';

/// Aba Preços: pesquisa de preço e histórico de compras.
class PrecosScreen extends StatelessWidget {
  const PrecosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Preços'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.manage_search_rounded), text: 'Pesquisar preço'),
              Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Compras'),
            ],
          ),
        ),
        body: const TabBarView(children: [PesquisaPrecoView(), ComprasView()]),
      ),
    );
  }
}

enum _Ordem {
  recentes('Mais recentes', 'data_emissao', 'desc'),
  antigas('Mais antigas', 'data_emissao', 'asc'),
  baratas('Menor preço', 'preco', 'asc'),
  caras('Maior preço', 'preco', 'desc');

  const _Ordem(this.rotulo, this.campo, this.direcao);

  final String rotulo;
  final String campo;
  final String direcao;
}

/// Histórico de itens comprados, com filtros.
class ComprasView extends ConsumerStatefulWidget {
  const ComprasView({super.key});

  @override
  ConsumerState<ComprasView> createState() => _ComprasViewState();
}

class _ComprasViewState extends ConsumerState<ComprasView> with AutomaticKeepAliveClientMixin {
  String _produto = '';
  String _local = '';
  DateTimeRange? _periodo;
  _Ordem _ordem = _Ordem.recentes;

  @override
  bool get wantKeepAlive => true;

  Future<void> _escolherPeriodo() async {
    final hoje = DateTime.now();
    final periodo = await showDateRangePicker(
      context: context,
      firstDate: DateTime(hoje.year - 10),
      lastDate: hoje,
      initialDateRange: _periodo,
      helpText: 'Período da compra',
    );
    if (periodo != null) {
      setState(() => _periodo = periodo);
    }
  }

  Future<void> _filtroLocal() async {
    final controller = TextEditingController(text: _local);
    final valor = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrar por local'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nome do mercado'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(''), child: const Text('Limpar')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (valor != null) {
      setState(() => _local = valor.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final api = ref.watch(mercadoApiProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: CampoBusca(
            hint: 'Produto comprado',
            onChanged: (v) => setState(() => _produto = v),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              FilterChip(
                avatar: const Icon(Icons.date_range_rounded, size: 18),
                label: Text(
                  _periodo == null
                      ? 'Período'
                      : '${AppFormatters.dataCurta(_periodo!.start)} a ${AppFormatters.dataCurta(_periodo!.end)}',
                ),
                selected: _periodo != null,
                onSelected: (_) => _escolherPeriodo(),
                onDeleted: _periodo == null ? null : () => setState(() => _periodo = null),
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: const Icon(Icons.storefront_rounded, size: 18),
                label: Text(_local.isEmpty ? 'Local' : _local),
                selected: _local.isNotEmpty,
                onSelected: (_) => _filtroLocal(),
                onDeleted: _local.isEmpty ? null : () => setState(() => _local = ''),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<_Ordem>(
                initialValue: _ordem,
                onSelected: (o) => setState(() => _ordem = o),
                itemBuilder: (_) => [
                  for (final o in _Ordem.values) PopupMenuItem(value: o, child: Text(o.rotulo)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.sort_rounded, size: 18),
                  label: Text(_ordem.rotulo),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PagedListView<Compra>(
            key: ValueKey('$_produto|$_local|$_periodo|$_ordem|${identityHashCode(api)}'),
            fetch: (page) => api.compras(
              produto: _produto,
              local: _local,
              dataInicio: _periodo?.start,
              dataFim: _periodo?.end,
              orderBy: _ordem.campo,
              orderDir: _ordem.direcao,
              page: page,
            ),
            headerBuilder: (context, primeira) => Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
              child: Text(
                '${primeira.total} itens comprados',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            itemBuilder: (context, compra, _) => CompraTile(compra: compra),
            vazio: const EmptyView(
              icon: Icons.receipt_long_outlined,
              titulo: 'Nenhuma compra encontrada',
              mensagem: 'Ajuste os filtros ou importe notas fiscais no sistema.',
            ),
          ),
        ),
      ],
    );
  }
}
