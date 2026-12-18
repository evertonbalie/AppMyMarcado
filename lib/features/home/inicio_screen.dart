import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/barcode_scanner_page.dart';
import '../../core/widgets/common.dart';
import '../../data/models/nota_recebida.dart';
import '../../data/models/produto.dart';
import '../../data/models/venda.dart';
import '../../data/providers.dart';
import '../nota_fiscal/presentation/screens/scanner_screen.dart';
import '../notas/notas_recebidas_screen.dart';
import '../pdv/caixa_screen.dart';
import '../produtos/produtos_screen.dart';
import '../produtos/vencendo_screen.dart';
import '../relatorio/relatorio_screen.dart';
import 'home_shell.dart';

final _hojeProvider = FutureProvider.autoDispose<CaixaResumo>((ref) {
  ref.watch(dadosVersaoProvider);
  return ref.watch(mercadoApiProvider).caixaResumo(data: DateTime.now());
});

final _vencendoProvider = FutureProvider.autoDispose<List<LoteVencendo>>((ref) {
  ref.watch(dadosVersaoProvider);
  return ref.watch(mercadoApiProvider).vencendo(dias: 30);
});

final _pendentesProvider = FutureProvider.autoDispose<int>((ref) async {
  ref.watch(dadosVersaoProvider);
  final pagina = await ref
      .watch(mercadoApiProvider)
      .notasRecebidas(status: StatusNota.pendente, perPage: 1);
  return pagina.total;
});

/// Tela inicial: resumo do dia e atalhos.
class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  void _irPara(BuildContext context, Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  Future<void> _atualizar(WidgetRef ref) async {
    ref.invalidate(_hojeProvider);
    ref.invalidate(_vencendoProvider);
    ref.invalidate(_pendentesProvider);
    await Future.wait<Object>([
      ref.read(_hojeProvider.future),
      ref.read(_vencendoProvider.future),
      ref.read(_pendentesProvider.future),
    ]).catchError((_) => <Object>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hoje = ref.watch(_hojeProvider);
    final vencendo = ref.watch(_vencendoProvider);
    final pendentes = ref.watch(_pendentesProvider);
    final host = Uri.tryParse(ref.watch(settingsProvider).valueOrNull?.baseUrl ?? '')?.host ?? '';
    final semConexao = hoje.hasError && !hoje.isLoading;

    String valor<T>(AsyncValue<T> async, String Function(T v) f) =>
        async.when(data: f, loading: () => '...', error: (_, _) => '—');

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _atualizar(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MyMarcado',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          AppFormatters.diaPorExtenso(DateTime.now()),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Etiqueta(
                    semConexao ? 'Sem conexão' : host,
                    cor: semConexao ? theme.colorScheme.error : const Color(0xFF2E7D32),
                    icon: semConexao ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                  ),
                ],
              ),
              if (semConexao) ...[
                const SizedBox(height: 12),
                AppCard(
                  color: theme.colorScheme.errorContainer,
                  onTap: () => _atualizar(ref),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off_rounded, color: theme.colorScheme.onErrorContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${AppException.mensagemDe(hoje.error)}\nToque para tentar de novo.',
                          style: TextStyle(color: theme.colorScheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => ref.read(homeTabProvider.notifier).state = HomeTab.vender.index,
                icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 26),
                label: const Text('Nova venda', style: TextStyle(fontSize: 18)),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
              ),
              const SectionTitle('Hoje'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.55,
                children: [
                  StatTile(
                    rotulo: 'Vendido hoje',
                    valor: valor(hoje, (r) => AppFormatters.moeda(r.totalValor)),
                    icon: Icons.payments_rounded,
                    onTap: () => _irPara(context, const CaixaScreen()),
                  ),
                  StatTile(
                    rotulo: 'Vendas hoje',
                    valor: valor(hoje, (r) => '${r.totalVendas}'),
                    icon: Icons.receipt_rounded,
                    cor: const Color(0xFF1565C0),
                    onTap: () => _irPara(context, const CaixaScreen()),
                  ),
                  StatTile(
                    rotulo: 'Lotes vencidos ou vencendo em 30 dias',
                    valor: valor(vencendo, (l) => '${l.length}'),
                    icon: Icons.event_busy_rounded,
                    cor: (vencendo.valueOrNull?.any((l) => l.diasParaVencer < 0) ?? false)
                        ? theme.colorScheme.error
                        : const Color(0xFFE65100),
                    onTap: () => _irPara(context, const VencendoScreen()),
                  ),
                  StatTile(
                    rotulo: 'Notas aguardando importação',
                    valor: valor(pendentes, (n) => '$n'),
                    icon: Icons.pending_actions_rounded,
                    cor: const Color(0xFF6A1B9A),
                    onTap: () => _irPara(context, const NotasRecebidasScreen()),
                  ),
                ],
              ),
              const SectionTitle('Atalhos'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
                children: [
                  BotaoAtalho(
                    icon: Icons.qr_code_scanner_rounded,
                    rotulo: 'Ler nota fiscal',
                    onTap: () => _irPara(context, const ScannerScreen()),
                  ),
                  BotaoAtalho(
                    icon: Icons.barcode_reader,
                    rotulo: 'Consultar produto',
                    cor: const Color(0xFF1565C0),
                    onTap: () async {
                      final codigo = await BarcodeScannerPage.ler(
                        context,
                        titulo: 'Consultar produto',
                      );
                      if (codigo != null && context.mounted) {
                        await abrirProdutoPorCodigo(context, ref, codigo);
                      }
                    },
                  ),
                  BotaoAtalho(
                    icon: Icons.point_of_sale_rounded,
                    rotulo: 'Caixa do dia',
                    cor: const Color(0xFF00875A),
                    onTap: () => _irPara(context, const CaixaScreen()),
                  ),
                  BotaoAtalho(
                    icon: Icons.show_chart_rounded,
                    rotulo: 'Pesquisar preço',
                    cor: const Color(0xFF6A1B9A),
                    onTap: () => ref.read(homeTabProvider.notifier).state = HomeTab.precos.index,
                  ),
                  BotaoAtalho(
                    icon: Icons.analytics_rounded,
                    rotulo: 'Relatório',
                    cor: const Color(0xFFB7791F),
                    onTap: () => _irPara(context, const RelatorioScreen()),
                  ),
                  BotaoAtalho(
                    icon: Icons.event_busy_rounded,
                    rotulo: 'Validades',
                    cor: const Color(0xFFC62828),
                    onTap: () => _irPara(context, const VencendoScreen()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
