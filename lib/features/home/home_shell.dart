import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pdv/carrinho.dart';
import '../pdv/pdv_screen.dart';
import '../precos/precos_screen.dart';
import '../produtos/produtos_screen.dart';
import 'inicio_screen.dart';
import 'mais_screen.dart';

enum HomeTab { inicio, produtos, vender, precos, mais }

/// Aba selecionada na barra inferior.
final homeTabProvider = StateProvider<int>((ref) => HomeTab.inicio.index);

/// Estrutura principal: 5 abas na barra inferior.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Abas já abertas. As outras só são montadas na primeira visita.
  final Set<int> _visitadas = {HomeTab.inicio.index};

  static const _telas = [
    InicioScreen(),
    ProdutosScreen(),
    PdvScreen(),
    PrecosScreen(),
    MaisScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final aba = ref.watch(homeTabProvider);
    _visitadas.add(aba);
    final itensCarrinho = ref.watch(carrinhoProvider).length;

    return PopScope(
      // O botão voltar do Android leva para o Início antes de sair do app.
      canPop: aba == HomeTab.inicio.index,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ref.read(homeTabProvider.notifier).state = HomeTab.inicio.index;
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: aba,
          children: [
            for (var i = 0; i < _telas.length; i++)
              _visitadas.contains(i) ? _telas[i] : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: aba,
          onDestinationSelected: (i) => ref.read(homeTabProvider.notifier).state = i,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início',
            ),
            const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2_rounded),
              label: 'Produtos',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: itensCarrinho > 0,
                label: Text('$itensCarrinho'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: itensCarrinho > 0,
                label: Text('$itensCarrinho'),
                child: const Icon(Icons.shopping_cart_rounded),
              ),
              label: 'Vender',
            ),
            const NavigationDestination(
              icon: Icon(Icons.show_chart_outlined),
              selectedIcon: Icon(Icons.show_chart_rounded),
              label: 'Preços',
            ),
            const NavigationDestination(
              icon: Icon(Icons.menu_rounded),
              selectedIcon: Icon(Icons.menu_open_rounded),
              label: 'Mais',
            ),
          ],
        ),
      ),
    );
  }
}
