import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/barcode_scanner_page.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list_view.dart';
import '../../data/models/produto.dart';
import '../../data/models/venda.dart';
import '../../data/providers.dart';
import '../produtos/produtos_widgets.dart';
import 'caixa_screen.dart';
import 'carrinho.dart';

/// PDV: monta o carrinho lendo códigos de barras e registra a venda.
class PdvScreen extends ConsumerStatefulWidget {
  const PdvScreen({super.key});

  @override
  ConsumerState<PdvScreen> createState() => _PdvScreenState();
}

class _PdvScreenState extends ConsumerState<PdvScreen> {
  CarrinhoNotifier get _carrinho => ref.read(carrinhoProvider.notifier);

  /// Adiciona ao carrinho. Pede o preço quando o produto não tem preço de venda.
  /// Retorna a mensagem para mostrar ao usuário, ou `null` se cancelou.
  Future<String?> _adicionar(ProdutoInfo produto) async {
    double? preco;
    final jaNoCarrinho = ref.read(carrinhoProvider).any((i) => i.produtoId == produto.id);
    if (produto.precoVenda <= 0 && !jaNoCarrinho) {
      preco = await pedirNumero(
        context,
        titulo: 'Preço de venda',
        mensagem: '"${produto.nome}" não tem preço cadastrado. Informe o preço desta venda.',
        prefixo: r'R$ ',
      );
      if (preco == null || preco <= 0) {
        return null;
      }
    }
    _carrinho.adicionar(produto, preco: preco);
    final qtd = ref.read(carrinhoProvider).firstWhere((i) => i.produtoId == produto.id).quantidade;
    return '✓ ${produto.nome} (${AppFormatters.quantidade(qtd)})';
  }

  Future<void> _lerCodigos() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BarcodeScannerPage(
          titulo: 'Ler produtos',
          onCodigo: (codigo) async {
            try {
              final produto = await ref.read(mercadoApiProvider).produtoPorCodigo(codigo);
              if (produto == null) {
                return 'Produto não encontrado: $codigo';
              }
              return await _adicionar(produto) ?? 'Produto não adicionado';
            } catch (error) {
              return 'Erro ao buscar $codigo. Tente de novo.';
            }
          },
        ),
      ),
    );
  }

  Future<void> _buscar() async {
    final produto = await abrirSheet<ProdutoInfo>(context, const ProdutoBuscaSheet());
    if (produto == null || !mounted) {
      return;
    }
    final msg = await _adicionar(produto);
    if (msg != null && mounted) {
      mostrarMensagem(context, msg);
    }
  }

  Future<void> _finalizar() async {
    final venda = await abrirSheet<VendaRegistrada>(context, const _PagamentoSheet());
    if (venda == null || !mounted) {
      return;
    }
    _carrinho.limpar();
    avisarDadosAlterados(ref);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 48),
        title: const Text('Venda registrada!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Total: ${AppFormatters.moeda(venda.total)}',
              style: const TextStyle(fontSize: 18),
            ),
            if (venda.valorRecebido > 0) ...[
              const SizedBox(height: 4),
              Text('Recebido: ${AppFormatters.moeda(venda.valorRecebido)}'),
              const SizedBox(height: 12),
              Text(
                'Troco: ${AppFormatters.moeda(venda.troco)}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Nova venda'),
          ),
        ],
      ),
    );
  }

  Future<void> _limpar() async {
    final ok = await confirmar(
      context,
      titulo: 'Limpar carrinho?',
      mensagem: 'Todos os itens serão removidos.',
      confirmar: 'Limpar',
      perigoso: true,
    );
    if (ok) {
      _carrinho.limpar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final itens = ref.watch(carrinhoProvider);
    final total = totalCarrinho(itens);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vender'),
        actions: [
          if (itens.isNotEmpty)
            IconButton(
              tooltip: 'Limpar carrinho',
              icon: const Icon(Icons.remove_shopping_cart_rounded),
              onPressed: _limpar,
            ),
          TextButton.icon(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const CaixaScreen())),
            icon: const Icon(Icons.point_of_sale_rounded),
            label: const Text('Caixa'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _lerCodigos,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Ler código'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _buscar,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Buscar'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: itens.isEmpty
                ? const SingleChildScrollView(
                    child: EmptyView(
                      icon: Icons.shopping_cart_outlined,
                      titulo: 'Carrinho vazio',
                      mensagem:
                          'Toque em "Ler código" e aponte a câmera para os produtos, '
                          'ou use "Buscar" para procurar pelo nome.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: itens.length,
                    itemBuilder: (context, index) => _ItemCarrinhoTile(
                      key: ValueKey(itens[index].produtoId),
                      item: itens[index],
                      posicao: index,
                    ),
                  ),
          ),
          Material(
            elevation: 8,
            color: theme.colorScheme.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${itens.length} ${itens.length == 1 ? 'item' : 'itens'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            AppFormatters.moeda(total),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: itens.isEmpty ? null : _finalizar,
                      icon: const Icon(Icons.payments_rounded),
                      label: const Text('Finalizar'),
                      style: FilledButton.styleFrom(minimumSize: const Size(150, 56)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCarrinhoTile extends ConsumerWidget {
  const _ItemCarrinhoTile({super.key, required this.item, required this.posicao});

  final ItemCarrinho item;
  final int posicao;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final carrinho = ref.read(carrinhoProvider.notifier);

    return Dismissible(
      key: ValueKey('dismiss-${item.produtoId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_rounded, color: theme.colorScheme.onError),
      ),
      onDismissed: (_) {
        carrinho.remover(item.produtoId);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${item.nome} removido'),
              action: SnackBarAction(
                label: 'Desfazer',
                onPressed: () => carrinho.restaurar(item, posicao),
              ),
            ),
          );
      },
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.nome,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final preco = await pedirNumero(
                      context,
                      titulo: 'Preço unitário',
                      inicial: item.precoUnitario,
                      prefixo: r'R$ ',
                    );
                    if (preco != null && preco > 0) {
                      carrinho.alterarPreco(item.produtoId, preco);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Text(
                          '${AppFormatters.moeda(item.precoUnitario)} un.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: item.precoUnitario != item.precoCadastrado
                                ? const Color(0xFFE65100)
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                _Stepper(
                  quantidade: item.quantidade,
                  onMenos: () => carrinho.alterarQuantidade(item.produtoId, item.quantidade - 1),
                  onMais: () => carrinho.alterarQuantidade(item.produtoId, item.quantidade + 1),
                  onDigitar: () async {
                    final qtd = await pedirNumero(
                      context,
                      titulo: 'Quantidade',
                      inicial: item.quantidade,
                    );
                    if (qtd != null) {
                      carrinho.alterarQuantidade(item.produtoId, qtd);
                    }
                  },
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  AppFormatters.moeda(item.total),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.quantidade,
    required this.onMenos,
    required this.onMais,
    required this.onDigitar,
  });

  final double quantidade;
  final VoidCallback onMenos;
  final VoidCallback onMais;
  final VoidCallback onDigitar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Menos',
            onPressed: onMenos,
            icon: Icon(quantidade <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded),
          ),
          InkWell(
            onTap: onDigitar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 36),
              child: Text(
                AppFormatters.quantidade(quantidade),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          IconButton(tooltip: 'Mais', onPressed: onMais, icon: const Icon(Icons.add_rounded)),
        ],
      ),
    );
  }
}

/// Pagamento: valor recebido e troco.
class _PagamentoSheet extends ConsumerStatefulWidget {
  const _PagamentoSheet();

  @override
  ConsumerState<_PagamentoSheet> createState() => _PagamentoSheetState();
}

class _PagamentoSheetState extends ConsumerState<_PagamentoSheet> {
  final _recebido = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _recebido.dispose();
    super.dispose();
  }

  Future<void> _confirmar(double total) async {
    final recebido = AppFormatters.lerNumero(_recebido.text);
    if (recebido != null && recebido > 0 && recebido + 0.001 < total) {
      mostrarMensagem(context, 'O valor recebido é menor que o total.', erro: true);
      return;
    }
    setState(() => _enviando = true);
    try {
      final itens = ref.read(carrinhoProvider).map((i) => i.paraEnvio()).toList();
      final venda = await ref
          .read(mercadoApiProvider)
          .registrarVenda(itens, valorRecebido: recebido);
      if (mounted) {
        Navigator.of(context).pop(venda);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _enviando = false);
        mostrarErro(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = totalCarrinho(ref.watch(carrinhoProvider));
    final recebido = AppFormatters.lerNumero(_recebido.text);
    final troco = recebido == null ? null : recebido - total;
    final sugestoes = <double>{
      for (final nota in [5.0, 10.0, 20.0, 50.0, 100.0, 200.0])
        if (nota > total) nota,
    }.take(4);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Total da venda', style: theme.textTheme.bodyMedium),
          Text(
            AppFormatters.moeda(total),
            style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _recebido,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [decimalInputFormatter],
            style: theme.textTheme.headlineSmall,
            decoration: const InputDecoration(
              labelText: 'Valor recebido (opcional)',
              prefixText: r'R$ ',
              helperText: 'Preencha para calcular o troco.',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('Valor exato'),
                onPressed: () =>
                    setState(() => _recebido.text = AppFormatters.numeroParaCampo(total)),
              ),
              for (final nota in sugestoes)
                ActionChip(
                  label: Text(AppFormatters.moeda(nota)),
                  onPressed: () =>
                      setState(() => _recebido.text = AppFormatters.numeroParaCampo(nota)),
                ),
            ],
          ),
          if (troco != null) ...[
            const SizedBox(height: 16),
            AppCard(
              color: (troco < 0 ? theme.colorScheme.error : const Color(0xFF2E7D32)).withValues(
                alpha: 0.1,
              ),
              child: Row(
                children: [
                  Text(troco < 0 ? 'Falta' : 'Troco', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    AppFormatters.moeda(troco.abs()),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: troco < 0 ? theme.colorScheme.error : const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _enviando ? null : () => _confirmar(total),
            icon: _enviando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded),
            label: const Text('Confirmar venda'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
          ),
        ],
      ),
    );
  }
}

/// Busca um produto pelo nome e devolve o escolhido.
class ProdutoBuscaSheet extends ConsumerStatefulWidget {
  const ProdutoBuscaSheet({super.key});

  @override
  ConsumerState<ProdutoBuscaSheet> createState() => _ProdutoBuscaSheetState();
}

class _ProdutoBuscaSheetState extends ConsumerState<ProdutoBuscaSheet> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(mercadoApiProvider);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: CampoBusca(
              hint: 'Nome ou código do produto',
              autofocus: true,
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          Expanded(
            child: PagedListView<ProdutoInfo>(
              key: ValueKey(_busca),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              fetch: (page) => api.produtos(busca: _busca, page: page),
              itemBuilder: (context, produto, _) =>
                  ProdutoTile(produto: produto, onTap: () => Navigator.of(context).pop(produto)),
              vazio: const EmptyView(
                icon: Icons.search_off_rounded,
                titulo: 'Nenhum produto encontrado',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pede um número em uma caixa de diálogo.
Future<double?> pedirNumero(
  BuildContext context, {
  required String titulo,
  String? mensagem,
  double? inicial,
  String? prefixo,
}) async {
  final controller = TextEditingController(
    text: inicial == null ? '' : AppFormatters.numeroParaCampo(inicial),
  );
  controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.text.length);
  final valor = await showDialog<double>(
    context: context,
    builder: (context) {
      void enviar() => Navigator.of(context).pop(AppFormatters.lerNumero(controller.text));
      return AlertDialog(
        title: Text(titulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (mensagem != null) ...[Text(mensagem), const SizedBox(height: 12)],
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [decimalInputFormatter],
              style: const TextStyle(fontSize: 22),
              decoration: InputDecoration(prefixText: prefixo),
              onSubmitted: (_) => enviar(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          FilledButton(
            onPressed: enviar,
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
  controller.dispose();
  return valor;
}
