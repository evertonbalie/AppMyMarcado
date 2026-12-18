import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/barcode_scanner_page.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list_view.dart';
import '../../data/models/produto.dart';
import '../../data/providers.dart';
import 'produto_detalhe_screen.dart';
import 'produtos_widgets.dart';
import 'vencendo_screen.dart';

/// Lista de produtos com busca por nome/código e leitura pela câmera.
class ProdutosScreen extends ConsumerStatefulWidget {
  const ProdutosScreen({super.key});

  @override
  ConsumerState<ProdutosScreen> createState() => _ProdutosScreenState();
}

class _ProdutosScreenState extends ConsumerState<ProdutosScreen> {
  String _busca = '';
  bool _comEstoque = false;

  Future<void> _lerCodigo() async {
    final codigo = await BarcodeScannerPage.ler(context);
    if (codigo == null || !mounted) {
      return;
    }
    await abrirProdutoPorCodigo(context, ref, codigo);
  }

  Future<void> _abrir(ProdutoInfo produto) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ProdutoDetalheScreen(produtoId: produto.id)));
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(mercadoApiProvider);
    final versao = ref.watch(dadosVersaoProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produtos'),
        actions: [
          IconButton(
            tooltip: 'Produtos vencendo',
            icon: const Icon(Icons.event_busy_rounded),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const VencendoScreen())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: CampoBusca(
              hint: 'Nome ou código de barras',
              onChanged: (value) => setState(() => _busca = value),
              trailing: IconButton(
                tooltip: 'Ler código com a câmera',
                icon: const Icon(Icons.qr_code_scanner_rounded),
                onPressed: _lerCodigo,
              ),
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
          const SizedBox(height: 6),
          Expanded(
            child: PagedListView<ProdutoInfo>(
              key: ValueKey('$_busca|$_comEstoque|$versao|${identityHashCode(api)}'),
              fetch: (page) => api.produtos(busca: _busca, comEstoque: _comEstoque, page: page),
              headerBuilder: (context, primeira) => Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(
                  '${primeira.total} ${primeira.total == 1 ? 'produto' : 'produtos'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              itemBuilder: (context, produto, _) =>
                  ProdutoTile(produto: produto, onTap: () => _abrir(produto)),
              vazio: EmptyView(
                icon: Icons.inventory_2_outlined,
                titulo: _busca.isEmpty ? 'Nenhum produto' : 'Nada encontrado',
                mensagem: _busca.isEmpty
                    ? 'Os produtos aparecem aqui depois de importar notas no sistema.'
                    : 'Tente outro nome ou leia o código de barras.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Busca o produto pelo código de barras e abre o detalhe.
Future<void> abrirProdutoPorCodigo(BuildContext context, WidgetRef ref, String codigo) async {
  final digitos = codigo.replaceAll(RegExp(r'\D'), '');
  if (digitos.length < 8 || digitos.length > 14) {
    mostrarMensagem(
      context,
      'Código "$codigo" não parece um código de barras de produto.',
      erro: true,
    );
    return;
  }
  try {
    final produto = await ref.read(mercadoApiProvider).produtoPorCodigo(digitos);
    if (!context.mounted) {
      return;
    }
    if (produto == null) {
      mostrarMensagem(context, 'Nenhum produto com o código $digitos.', erro: true);
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ProdutoDetalheScreen(produtoId: produto.id)));
  } catch (error) {
    if (context.mounted) {
      mostrarErro(context, error);
    }
  }
}
