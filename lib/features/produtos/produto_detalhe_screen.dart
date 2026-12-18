import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/app_error_view.dart';
import '../../core/widgets/barcode_scanner_page.dart';
import '../../core/widgets/common.dart';
import '../../data/models/produto.dart';
import '../../data/providers.dart';
import '../precos/pesquisa_preco_screen.dart';
import 'produtos_widgets.dart';

final produtoDetalheProvider = FutureProvider.autoDispose.family<ProdutoDetalhe, int>((ref, id) {
  ref.watch(dadosVersaoProvider);
  return ref.watch(mercadoApiProvider).produto(id);
});

/// Lotes incluindo os zerados (`?todos=1`).
final lotesTodosProvider = FutureProvider.autoDispose.family<List<Lote>, int>((ref, id) {
  ref.watch(dadosVersaoProvider);
  return ref.watch(mercadoApiProvider).lotes(id, todos: true);
});

/// Detalhe do produto: preço, estoque por lote e ações de estoque.
class ProdutoDetalheScreen extends ConsumerStatefulWidget {
  const ProdutoDetalheScreen({super.key, required this.produtoId});

  final int produtoId;

  @override
  ConsumerState<ProdutoDetalheScreen> createState() => _ProdutoDetalheScreenState();
}

class _ProdutoDetalheScreenState extends ConsumerState<ProdutoDetalheScreen> {
  bool _mostrarZerados = false;

  Future<void> _movimentar(ProdutoDetalhe produto, OperacaoEstoque operacao) async {
    final resultado = await abrirSheet<MovimentacaoResultado>(
      context,
      MovimentacaoSheet(produto: produto, operacao: operacao),
    );
    if (resultado == null || !mounted) {
      return;
    }
    avisarDadosAlterados(ref);
    if (resultado.quantidadeNaoBaixada > 0) {
      mostrarMensagem(
        context,
        'Faltou estoque: ${AppFormatters.quantidade(resultado.quantidadeNaoBaixada)} '
        'não foram baixados.',
        erro: true,
      );
    } else {
      mostrarMensagem(context, '${operacao.rotulo} registrada.');
    }
  }

  Future<void> _editar(ProdutoDetalhe produto) async {
    final salvo = await abrirSheet<bool>(context, EditarProdutoSheet(produto: produto));
    if (salvo == true && mounted) {
      avisarDadosAlterados(ref);
      mostrarMensagem(context, 'Produto atualizado.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(produtoDetalheProvider(widget.produtoId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produto'),
        actions: [
          if (async.valueOrNull != null)
            IconButton(
              tooltip: 'Editar preço e código',
              icon: const Icon(Icons.edit_rounded),
              onPressed: () => _editar(async.value!),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: async.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppErrorView(
          error: error,
          onRetry: () => ref.invalidate(produtoDetalheProvider(widget.produtoId)),
        ),
        data: (produto) => RefreshIndicator(
          onRefresh: () => ref.refresh(produtoDetalheProvider(widget.produtoId).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _Cabecalho(produto: produto),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _BotaoOperacao(
                      icon: Icons.add_box_rounded,
                      rotulo: 'Entrada',
                      cor: const Color(0xFF2E7D32),
                      onTap: () => _movimentar(produto, OperacaoEstoque.entrada),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BotaoOperacao(
                      icon: Icons.indeterminate_check_box_rounded,
                      rotulo: 'Saída',
                      cor: const Color(0xFFC62828),
                      onTap: () => _movimentar(produto, OperacaoEstoque.saida),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BotaoOperacao(
                      icon: Icons.tune_rounded,
                      rotulo: 'Ajuste',
                      cor: const Color(0xFF1565C0),
                      onTap: () => _movimentar(produto, OperacaoEstoque.ajuste),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PesquisaPrecoScreen(termoInicial: produto.nome),
                  ),
                ),
                icon: const Icon(Icons.show_chart_rounded),
                label: const Text('Ver histórico de preços de compra'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
              SectionTitle(
                'Lotes e validade',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Zerados', style: Theme.of(context).textTheme.bodySmall),
                    Switch(
                      value: _mostrarZerados,
                      onChanged: (v) => setState(() => _mostrarZerados = v),
                    ),
                  ],
                ),
              ),
              if (_mostrarZerados)
                _LotesTodos(produtoId: produto.id)
              else
                _ListaLotes(lotes: produto.lotes),
              if (produto.ultimaCompra != null) ...[
                const SectionTitle('Última compra'),
                _UltimaCompraCard(compra: produto.ultimaCompra!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.produto});

  final ProdutoDetalhe produto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final margem = produto.margemPercentual;

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            produto.nome,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
          ),
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: produto.codigoBarras == null
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: produto.codigoBarras!));
                    if (context.mounted) {
                      mostrarMensagem(context, 'Código copiado.');
                    }
                  },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_2_rounded, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  produto.codigoBarras ?? 'Sem código de barras',
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Numero(
                  rotulo: 'Preço de venda',
                  valor: produto.precoVenda > 0
                      ? AppFormatters.moeda(produto.precoVenda)
                      : 'Sem preço',
                  cor: produto.precoVenda > 0 ? scheme.primary : scheme.error,
                  grande: true,
                ),
              ),
              Expanded(
                child: _Numero(
                  rotulo: 'Estoque',
                  valor: AppFormatters.quantidade(produto.estoqueTotal),
                  cor: corEstoque(context, produto.estoqueTotal),
                  grande: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Numero(
                  rotulo: 'Último custo',
                  valor: AppFormatters.moedaOuTraco(produto.ultimaCompra?.preco),
                ),
              ),
              Expanded(
                child: _Numero(
                  rotulo: 'Margem',
                  valor: margem == null ? '—' : AppFormatters.percentual(margem),
                  cor: margem == null
                      ? null
                      : (margem < 0 ? scheme.error : const Color(0xFF2E7D32)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({required this.rotulo, required this.valor, this.cor, this.grande = false});

  final String rotulo;
  final String valor;
  final Color? cor;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: (grande ? theme.textTheme.headlineSmall : theme.textTheme.titleMedium)?.copyWith(
            fontWeight: FontWeight.w800,
            color: cor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _BotaoOperacao extends StatelessWidget {
  const _BotaoOperacao({
    required this.icon,
    required this.rotulo,
    required this.cor,
    required this.onTap,
  });

  final IconData icon;
  final String rotulo;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: cor.withValues(alpha: 0.12),
        foregroundColor: cor,
        padding: const EdgeInsets.symmetric(vertical: 14),
        minimumSize: const Size(0, 64),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 26),
          const SizedBox(height: 4),
          Text(rotulo, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ListaLotes extends StatelessWidget {
  const _ListaLotes({required this.lotes});

  final List<Lote> lotes;

  @override
  Widget build(BuildContext context) {
    if (lotes.isEmpty) {
      return const AppCard(
        child: Text('Nenhum lote com saldo. Use "Entrada" para adicionar estoque.'),
      );
    }
    return Column(children: [for (final lote in lotes) _LoteTile(lote: lote)]);
  }
}

class _LotesTodos extends ConsumerWidget {
  const _LotesTodos({required this.produtoId});

  final int produtoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(lotesTodosProvider(produtoId))
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => AppErrorView(
            compact: true,
            error: error,
            onRetry: () => ref.invalidate(lotesTodosProvider(produtoId)),
          ),
          data: (lotes) => _ListaLotes(lotes: lotes),
        );
  }
}

class _LoteTile extends StatelessWidget {
  const _LoteTile({required this.lote});

  final Lote lote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final situacao = lote.situacao;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(situacao.icone, color: situacao.cor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lote.validade == null
                      ? 'Sem validade'
                      : 'Validade ${AppFormatters.data(lote.validade!)}',
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  textoPrazo(lote.diasParaVencer),
                  style: theme.textTheme.bodySmall?.copyWith(color: situacao.cor),
                ),
              ],
            ),
          ),
          Text(
            AppFormatters.quantidade(lote.quantidade),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 4),
          Text('un', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _UltimaCompraCard extends StatelessWidget {
  const _UltimaCompraCard({required this.compra});

  final UltimaCompra compra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.storefront_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(compra.local ?? 'Local não informado', style: theme.textTheme.bodyLarge),
                if (compra.dataEmissao != null)
                  Text(
                    AppFormatters.dataHora(compra.dataEmissao!),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            AppFormatters.moeda(compra.preco),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Formulário de entrada / saída / ajuste
// ---------------------------------------------------------------------------

class MovimentacaoSheet extends ConsumerStatefulWidget {
  const MovimentacaoSheet({super.key, required this.produto, required this.operacao});

  final ProdutoDetalhe produto;
  final OperacaoEstoque operacao;

  @override
  ConsumerState<MovimentacaoSheet> createState() => _MovimentacaoSheetState();
}

class _MovimentacaoSheetState extends ConsumerState<MovimentacaoSheet> {
  final _quantidade = TextEditingController();
  DateTime? _validade;
  bool _enviando = false;
  String? _erro;

  bool get _usaValidade => widget.operacao != OperacaoEstoque.saida;

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _validade ?? hoje.add(const Duration(days: 30)),
      firstDate: DateTime(hoje.year - 2),
      lastDate: DateTime(hoje.year + 10),
      helpText: 'Data de validade',
    );
    if (data != null) {
      setState(() => _validade = data);
    }
  }

  Future<void> _salvar() async {
    final qtd = AppFormatters.lerNumero(_quantidade.text);
    final aceitaZero = widget.operacao == OperacaoEstoque.ajuste;
    if (qtd == null || qtd < 0 || (qtd == 0 && !aceitaZero)) {
      setState(
        () => _erro = aceitaZero
            ? 'Informe a quantidade (0 ou mais).'
            : 'Informe uma quantidade maior que zero.',
      );
      return;
    }

    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final resultado = await ref
          .read(mercadoApiProvider)
          .movimentar(
            widget.produto.id,
            operacao: widget.operacao,
            quantidade: qtd,
            validade: _usaValidade ? _validade : null,
          );
      if (mounted) {
        Navigator.of(context).pop(resultado);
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
    final validadesExistentes =
        widget.produto.lotes.map((l) => l.validade).whereType<DateTime>().toSet().toList()..sort();

    final ajuda = switch (widget.operacao) {
      OperacaoEstoque.entrada => 'Soma a quantidade no lote da validade escolhida.',
      OperacaoEstoque.saida => 'Baixa primeiro dos lotes que vencem antes (FIFO).',
      OperacaoEstoque.ajuste =>
        'Define a quantidade exata do lote da validade escolhida (use após contar o estoque).',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${widget.operacao.rotulo} de estoque',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(widget.produto.nome, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(
            ajuda,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _quantidade,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [decimalInputFormatter],
            style: theme.textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: widget.operacao == OperacaoEstoque.ajuste
                  ? 'Quantidade contada'
                  : 'Quantidade',
              prefixIcon: const Icon(Icons.numbers_rounded),
              errorText: _erro,
            ),
            onChanged: (_) {
              if (_erro != null) {
                setState(() => _erro = null);
              }
            },
          ),
          if (_usaValidade) ...[
            const SizedBox(height: 18),
            Text('Validade do lote', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Sem validade'),
                  selected: _validade == null,
                  onSelected: (_) => setState(() => _validade = null),
                ),
                for (final data in validadesExistentes)
                  ChoiceChip(
                    label: Text(AppFormatters.data(data)),
                    selected: _validade != null && DateUtils.isSameDay(_validade, data),
                    onSelected: (_) => setState(() => _validade = data),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    _validade != null &&
                            !validadesExistentes.any((d) => DateUtils.isSameDay(d, _validade))
                        ? AppFormatters.data(_validade!)
                        : 'Outra data',
                  ),
                  onPressed: _escolherData,
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _enviando ? null : _salvar,
            icon: _enviando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded),
            label: Text('Confirmar ${widget.operacao.rotulo.toLowerCase()}'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edição de preço de venda e código de barras
// ---------------------------------------------------------------------------

class EditarProdutoSheet extends ConsumerStatefulWidget {
  const EditarProdutoSheet({super.key, required this.produto});

  final ProdutoDetalhe produto;

  @override
  ConsumerState<EditarProdutoSheet> createState() => _EditarProdutoSheetState();
}

class _EditarProdutoSheetState extends ConsumerState<EditarProdutoSheet> {
  late final _preco = TextEditingController(
    text: widget.produto.precoVenda > 0
        ? AppFormatters.numeroParaCampo(widget.produto.precoVenda)
        : '',
  );
  late final _codigo = TextEditingController(text: widget.produto.codigoBarras ?? '');
  bool _enviando = false;
  String? _erroPreco;
  String? _erroCodigo;

  @override
  void dispose() {
    _preco.dispose();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _lerCodigo() async {
    final codigo = await BarcodeScannerPage.ler(context);
    if (codigo != null && mounted) {
      setState(() => _codigo.text = codigo.replaceAll(RegExp(r'\D'), ''));
    }
  }

  Future<void> _salvar() async {
    final preco = AppFormatters.lerNumero(_preco.text);
    final codigo = _codigo.text.trim();

    String? erroPreco;
    String? erroCodigo;
    if (preco == null || preco < 0) {
      erroPreco = 'Informe o preço de venda.';
    }
    if (codigo.isNotEmpty && !RegExp(r'^\d{8,14}$').hasMatch(codigo)) {
      erroCodigo = 'O código deve ter de 8 a 14 números.';
    }
    setState(() {
      _erroPreco = erroPreco;
      _erroCodigo = erroCodigo;
    });
    if (erroPreco != null || erroCodigo != null) {
      return;
    }

    final mudouPreco = preco != widget.produto.precoVenda;
    final mudouCodigo = codigo != (widget.produto.codigoBarras ?? '');
    if (!mudouPreco && !mudouCodigo) {
      Navigator.of(context).pop(false);
      return;
    }

    setState(() => _enviando = true);
    try {
      await ref
          .read(mercadoApiProvider)
          .atualizarProduto(
            widget.produto.id,
            precoVenda: mudouPreco ? preco : null,
            codigoBarras: mudouCodigo ? codigo : null,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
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
    final custo = widget.produto.ultimaCompra?.preco;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Editar produto',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(widget.produto.nome, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          TextField(
            controller: _preco,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [decimalInputFormatter],
            style: theme.textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: 'Preço de venda',
              prefixText: r'R$ ',
              errorText: _erroPreco,
              helperText: custo == null ? null : 'Último custo: ${AppFormatters.moeda(custo)}',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _codigo,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(14),
            ],
            decoration: InputDecoration(
              labelText: 'Código de barras',
              helperText: 'Deixe vazio para remover o código.',
              errorText: _erroCodigo,
              prefixIcon: const Icon(Icons.qr_code_2_rounded),
              suffixIcon: IconButton(
                tooltip: 'Ler com a câmera',
                icon: const Icon(Icons.qr_code_scanner_rounded),
                onPressed: _lerCodigo,
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _enviando ? null : _salvar,
            icon: _enviando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}
