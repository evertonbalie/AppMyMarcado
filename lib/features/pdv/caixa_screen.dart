import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/app_error_view.dart';
import '../../core/widgets/common.dart';
import '../../data/models/venda.dart';
import '../../data/providers.dart';

/// Dados do caixa de um dia: resumo + todas as vendas.
class CaixaDia {
  const CaixaDia({required this.resumo, required this.vendas});

  final CaixaResumo resumo;
  final List<Venda> vendas;

  bool get temAbertas => vendas.any((v) => !v.fechado);
  bool get todasFechadas => vendas.isNotEmpty && !temAbertas;
}

final caixaDiaProvider = FutureProvider.autoDispose.family<CaixaDia, DateTime>((ref, dia) async {
  ref.watch(dadosVersaoProvider);
  final api = ref.watch(mercadoApiProvider);

  Future<List<Venda>> todasAsVendas() async {
    final vendas = <Venda>[];
    for (var page = 1; page <= 20; page++) {
      final pagina = await api.vendas(data: dia, page: page, perPage: 200);
      vendas.addAll(pagina.itens);
      if (!pagina.temMais) {
        break;
      }
    }
    vendas.sort((a, b) => (b.dataVenda ?? DateTime(0)).compareTo(a.dataVenda ?? DateTime(0)));
    return vendas;
  }

  final resumo = api.caixaResumo(data: dia);
  final vendas = todasAsVendas();
  await Future.wait<Object>([resumo, vendas]);
  return CaixaDia(resumo: await resumo, vendas: await vendas);
});

/// Caixa do dia: totais, vendas, estorno e fechamento.
class CaixaScreen extends ConsumerStatefulWidget {
  const CaixaScreen({super.key});

  @override
  ConsumerState<CaixaScreen> createState() => _CaixaScreenState();
}

class _CaixaScreenState extends ConsumerState<CaixaScreen> {
  DateTime _dia = DateUtils.dateOnly(DateTime.now());

  bool get _ehHoje => DateUtils.isSameDay(_dia, DateTime.now());

  void _mudarDia(int delta) {
    final novo = _dia.add(Duration(days: delta));
    if (novo.isAfter(DateTime.now())) {
      return;
    }
    setState(() => _dia = DateUtils.dateOnly(novo));
  }

  Future<void> _escolherDia() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (data != null) {
      setState(() => _dia = DateUtils.dateOnly(data));
    }
  }

  Future<void> _estornar(Venda venda) async {
    final ok = await confirmar(
      context,
      titulo: 'Estornar venda?',
      mensagem:
          '${AppFormatters.quantidade(venda.quantidade)} × ${venda.nomeProduto} '
          '(${AppFormatters.moeda(venda.valorTotal)}).\n\n'
          'O estoque será devolvido e a venda será apagada.',
      confirmar: 'Estornar',
      perigoso: true,
    );
    if (!ok || !mounted) {
      return;
    }
    try {
      await ref.read(mercadoApiProvider).estornarVenda(venda.id);
      if (mounted) {
        avisarDadosAlterados(ref);
        mostrarMensagem(context, 'Venda estornada.');
      }
    } catch (error) {
      if (mounted) {
        mostrarErro(context, error);
      }
    }
  }

  Future<void> _fecharCaixa(CaixaDia caixa) async {
    final abertas = caixa.vendas.where((v) => !v.fechado).toList();
    final valor = abertas.fold<double>(0, (s, v) => s + v.valorTotal);
    final ok = await confirmar(
      context,
      titulo: 'Fechar o caixa?',
      mensagem:
          '${abertas.length} vendas em aberto (${AppFormatters.moeda(valor)}) serão fechadas '
          'em ${AppFormatters.data(_dia)}.\n\nDepois de fechadas, não podem ser estornadas.',
      confirmar: 'Fechar caixa',
    );
    if (!ok || !mounted) {
      return;
    }
    try {
      final r = await ref.read(mercadoApiProvider).fecharCaixa(data: _dia);
      if (mounted) {
        avisarDadosAlterados(ref);
        mostrarMensagem(
          context,
          'Caixa fechado: ${r.vendasFechadasAgora} vendas, ${AppFormatters.moeda(r.totalValor)}.',
        );
      }
    } catch (error) {
      if (mounted) {
        mostrarErro(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(caixaDiaProvider(_dia));
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Caixa do dia')),
        bottomNavigationBar: async.valueOrNull?.temAbertas == true
            ? SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: () => _fecharCaixa(async.value!),
                  icon: const Icon(Icons.lock_rounded),
                  label: const Text('Fechar caixa'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                ),
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Dia anterior',
                    onPressed: () => _mudarDia(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _escolherDia,
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(
                        _ehHoje
                            ? 'Hoje, ${AppFormatters.data(_dia)}'
                            : AppFormatters.diaPorExtenso(_dia),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próximo dia',
                    onPressed: _ehHoje ? null : () => _mudarDia(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: async.when(
                skipLoadingOnRefresh: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(caixaDiaProvider(_dia)),
                ),
                data: (caixa) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: _Resumo(caixa: caixa),
                    ),
                    TabBar(
                      tabs: [
                        Tab(text: 'Vendas (${caixa.vendas.length})'),
                        Tab(text: 'Por produto (${caixa.resumo.porProduto.length})'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          RefreshIndicator(
                            onRefresh: () => ref.refresh(caixaDiaProvider(_dia).future),
                            child: caixa.vendas.isEmpty
                                ? ListView(
                                    children: const [
                                      EmptyView(
                                        icon: Icons.receipt_outlined,
                                        titulo: 'Nenhuma venda neste dia',
                                      ),
                                    ],
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                                    itemCount: caixa.vendas.length,
                                    itemBuilder: (context, i) => _VendaTile(
                                      venda: caixa.vendas[i],
                                      onEstornar: () => _estornar(caixa.vendas[i]),
                                    ),
                                  ),
                          ),
                          ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            children: [
                              if (caixa.resumo.porProduto.isEmpty)
                                const EmptyView(
                                  icon: Icons.inventory_2_outlined,
                                  titulo: 'Nada vendido',
                                ),
                              for (final p in caixa.resumo.porProduto)
                                AppCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.nomeProduto, style: theme.textTheme.bodyLarge),
                                            Text(
                                              '${AppFormatters.quantidade(p.totalQtd)} × '
                                              '${AppFormatters.moeda(p.precoUnitario)}',
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        AppFormatters.moeda(p.totalValor),
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.caixa});

  final CaixaDia caixa;

  @override
  Widget build(BuildContext context) {
    final r = caixa.resumo;
    final (status, cor) = caixa.vendas.isEmpty
        ? ('Sem vendas', Colors.grey)
        : caixa.todasFechadas
        ? ('Caixa fechado', const Color(0xFF2E7D32))
        : ('Caixa aberto', const Color(0xFFE65100));

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: StatTile(
                rotulo: 'Total vendido',
                valor: AppFormatters.moeda(r.totalValor),
                icon: Icons.payments_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: StatTile(
                rotulo: 'Vendas',
                valor: '${r.totalVendas}',
                icon: Icons.receipt_rounded,
                cor: const Color(0xFF1565C0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Etiqueta(
              status,
              cor: cor,
              icon: caixa.todasFechadas ? Icons.lock_rounded : Icons.lock_open_rounded,
            ),
            const Spacer(),
            Text(
              '${AppFormatters.quantidade(r.totalItens)} itens vendidos',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _VendaTile extends StatelessWidget {
  const _VendaTile({required this.venda, required this.onEstornar});

  final Venda venda;
  final VoidCallback onEstornar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                venda.dataVenda == null ? '--:--' : AppFormatters.hora(venda.dataVenda!),
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Icon(
                venda.fechado ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 14,
                color: venda.fechado ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  venda.nomeProduto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  '${AppFormatters.quantidade(venda.quantidade)} × ${AppFormatters.moeda(venda.precoUnitario)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            AppFormatters.moeda(venda.valorTotal),
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (!venda.fechado)
            IconButton(
              tooltip: 'Estornar',
              onPressed: onEstornar,
              icon: Icon(Icons.undo_rounded, color: theme.colorScheme.error),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
