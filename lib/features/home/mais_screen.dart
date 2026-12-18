import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../nota_fiscal/presentation/screens/scanner_screen.dart';
import '../notas/notas_recebidas_screen.dart';
import '../pdv/caixa_screen.dart';
import '../produtos/vencendo_screen.dart';
import '../relatorio/relatorio_screen.dart';
import '../settings/settings_screen.dart';

/// Aba "Mais": notas fiscais, relatórios e configurações.
class MaisScreen extends ConsumerWidget {
  const MaisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(settingsProvider).valueOrNull?.baseUrl ?? '';

    void abrir(Widget tela) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mais')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const SectionTitle('Notas fiscais'),
          _Opcao(
            icon: Icons.qr_code_scanner_rounded,
            titulo: 'Ler nota fiscal',
            subtitulo: 'Envia o QR Code da NFC-e/NF-e para importação',
            onTap: () => abrir(const ScannerScreen()),
          ),
          _Opcao(
            icon: Icons.list_alt_rounded,
            titulo: 'Notas enviadas',
            subtitulo: 'Fila de importação e status de cada nota',
            onTap: () => abrir(const NotasRecebidasScreen()),
          ),
          const SectionTitle('Gestão'),
          _Opcao(
            icon: Icons.point_of_sale_rounded,
            titulo: 'Caixa do dia',
            subtitulo: 'Vendas, estornos e fechamento de caixa',
            onTap: () => abrir(const CaixaScreen()),
          ),
          _Opcao(
            icon: Icons.analytics_rounded,
            titulo: 'Relatório de produtos',
            subtitulo: 'Preço de venda x custo, margem e valor do estoque',
            onTap: () => abrir(const RelatorioScreen()),
          ),
          _Opcao(
            icon: Icons.event_busy_rounded,
            titulo: 'Validade dos produtos',
            subtitulo: 'Lotes vencidos e perto de vencer',
            onTap: () => abrir(const VencendoScreen()),
          ),
          const SectionTitle('Aplicativo'),
          _Opcao(
            icon: Icons.settings_rounded,
            titulo: 'Configurações da API',
            subtitulo: url,
            onTap: () => abrir(const SettingsScreen()),
          ),
        ],
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.icon,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  final IconData icon;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (subtitulo.isNotEmpty)
                  Text(
                    subtitulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
