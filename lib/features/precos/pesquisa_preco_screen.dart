import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/app_error_view.dart';
import '../../core/widgets/common.dart';
import '../../data/models/compra.dart';
import '../../data/providers.dart';
import 'compra_tile.dart';

/// Resultado da pesquisa de preço de um produto.
class PesquisaPreco {
  const PesquisaPreco({
    required this.estatisticas,
    required this.historico,
    required this.melhores,
  });

  final EstatisticasPreco estatisticas;
  final List<PontoPreco> historico;
  final List<Compra> melhores;
}

final pesquisaPrecoProvider = FutureProvider.autoDispose.family<PesquisaPreco, String>((
  ref,
  termo,
) async {
  final api = ref.watch(mercadoApiProvider);
  final estatisticas = api.estatisticasPreco(termo);
  final historico = api.historicoPreco(termo);
  final melhores = api.melhoresPrecos(termo, limit: 10);
  // Future.wait repassa o primeiro erro como veio (AppException).
  await Future.wait<Object>([estatisticas, historico, melhores]);
  return PesquisaPreco(
    estatisticas: await estatisticas,
    historico: await historico,
    melhores: await melhores,
  );
});

/// Tela própria (aberta a partir do produto).
class PesquisaPrecoScreen extends StatelessWidget {
  const PesquisaPrecoScreen({super.key, this.termoInicial = ''});

  final String termoInicial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de preços')),
      body: PesquisaPrecoView(termoInicial: termoInicial),
    );
  }
}

/// Pesquisa: menor, média e maior preço, gráfico e onde comprou mais barato.
class PesquisaPrecoView extends ConsumerStatefulWidget {
  const PesquisaPrecoView({super.key, this.termoInicial = ''});

  final String termoInicial;

  @override
  ConsumerState<PesquisaPrecoView> createState() => _PesquisaPrecoViewState();
}

class _PesquisaPrecoViewState extends ConsumerState<PesquisaPrecoView>
    with AutomaticKeepAliveClientMixin {
  late String _termo = widget.termoInicial.trim();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final valido = _termo.length >= 2;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: CampoBusca(
            hint: 'Nome do produto (ex.: arroz)',
            inicial: _termo,
            onChanged: (v) => setState(() => _termo = v),
          ),
        ),
        Expanded(
          child: !valido
              ? const SingleChildScrollView(
                  child: EmptyView(
                    icon: Icons.manage_search_rounded,
                    titulo: 'Pesquise um produto',
                    mensagem:
                        'Digite pelo menos 2 letras para ver o menor preço já pago, '
                        'a média, o gráfico e onde foi mais barato.',
                  ),
                )
              : _Resultado(termo: _termo),
        ),
      ],
    );
  }
}

class _Resultado extends ConsumerWidget {
  const _Resultado({required this.termo});

  final String termo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(pesquisaPrecoProvider(termo))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorView(
            error: error,
            onRetry: () => ref.invalidate(pesquisaPrecoProvider(termo)),
          ),
          data: (r) {
            if (r.estatisticas.quantidadeRegistros == 0) {
              return const SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.search_off_rounded,
                  titulo: 'Nenhuma compra encontrada',
                  mensagem: 'Não há compras com esse nome nas notas importadas.',
                ),
              );
            }
            final scheme = Theme.of(context).colorScheme;
            return RefreshIndicator(
              onRefresh: () => ref.refresh(pesquisaPrecoProvider(termo).future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                children: [
                  Text(
                    '${r.estatisticas.quantidadeRegistros} compras encontradas',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          rotulo: 'Menor preço',
                          valor: AppFormatters.moedaOuTraco(r.estatisticas.minimo),
                          cor: const Color(0xFF2E7D32),
                          icon: Icons.south_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatTile(
                          rotulo: 'Média',
                          valor: AppFormatters.moedaOuTraco(r.estatisticas.media),
                          cor: scheme.primary,
                          icon: Icons.drag_handle_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatTile(
                          rotulo: 'Maior preço',
                          valor: AppFormatters.moedaOuTraco(r.estatisticas.maximo),
                          cor: scheme.error,
                          icon: Icons.north_rounded,
                        ),
                      ),
                    ],
                  ),
                  if (r.historico.length >= 2) ...[
                    const SectionTitle('Evolução do preço'),
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
                      child: SizedBox(height: 220, child: _Grafico(pontos: r.historico)),
                    ),
                  ],
                  const SectionTitle('Onde foi mais barato'),
                  for (final compra in r.melhores) CompraTile(compra: compra),
                ],
              ),
            );
          },
        );
  }
}

class _Grafico extends StatelessWidget {
  const _Grafico({required this.pontos});

  final List<PontoPreco> pontos;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ordenados = [...pontos]
      ..sort((a, b) => (a.data ?? DateTime(1970)).compareTo(b.data ?? DateTime(1970)));
    final spots = [
      for (var i = 0; i < ordenados.length; i++) FlSpot(i.toDouble(), ordenados[i].preco),
    ];
    final precos = ordenados.map((p) => p.preco);
    final minY = precos.reduce((a, b) => a < b ? a : b);
    final maxY = precos.reduce((a, b) => a > b ? a : b);
    final margem = ((maxY - minY) * 0.15).clamp(0.1, double.infinity);
    final passo = (ordenados.length / 4).ceilToDouble().clamp(1, double.infinity).toDouble();

    return LineChart(
      LineChartData(
        minY: (minY - margem).clamp(0, double.infinity).toDouble(),
        maxY: maxY + margem,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 0.6),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(AppFormatters.moeda(value), style: const TextStyle(fontSize: 10)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: passo,
              reservedSize: 26,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= ordenados.length || value != i.toDouble()) {
                  return const SizedBox.shrink();
                }
                final data = ordenados[i].data;
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    data == null ? '' : AppFormatters.dataCurta(data),
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItems: (spots) => spots.map((s) {
              final p = ordenados[s.x.toInt()];
              return LineTooltipItem(
                '${AppFormatters.moeda(p.preco)}\n'
                '${p.data == null ? '' : AppFormatters.data(p.data!)}'
                '${p.local == null ? '' : '\n${p.local}'}',
                TextStyle(color: scheme.onInverseSurface, fontSize: 11),
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: scheme.primary,
            barWidth: 3,
            dotData: FlDotData(show: spots.length <= 30),
            belowBarData: BarAreaData(show: true, color: scheme.primary.withValues(alpha: 0.12)),
          ),
        ],
      ),
    );
  }
}
