import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list_view.dart';
import '../../data/models/nota_recebida.dart';
import '../../data/providers.dart';
import '../nota_fiscal/presentation/screens/nota_detalhe_screen.dart';
import '../nota_fiscal/presentation/screens/scanner_screen.dart';

extension StatusNotaVisual on StatusNota {
  Color get cor => switch (this) {
    StatusNota.pendente => const Color(0xFFB7791F),
    StatusNota.processando => const Color(0xFF1565C0),
    StatusNota.importada => const Color(0xFF2E7D32),
    StatusNota.erro => const Color(0xFFC62828),
  };

  IconData get icone => switch (this) {
    StatusNota.pendente => Icons.hourglass_top_rounded,
    StatusNota.processando => Icons.sync_rounded,
    StatusNota.importada => Icons.check_circle_rounded,
    StatusNota.erro => Icons.error_rounded,
  };
}

/// Fila de chaves de NF-e/NFC-e enviadas pelo app.
class NotasRecebidasScreen extends ConsumerStatefulWidget {
  const NotasRecebidasScreen({super.key});

  @override
  ConsumerState<NotasRecebidasScreen> createState() => _NotasRecebidasScreenState();
}

class _NotasRecebidasScreenState extends ConsumerState<NotasRecebidasScreen> {
  StatusNota? _status;

  Future<void> _lerNota() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ScannerScreen()));
    if (mounted) {
      avisarDadosAlterados(ref);
    }
  }

  Future<void> _abrir(NotaRecebida nota) async {
    final alterou = await abrirSheet<bool>(context, _NotaSheet(nota: nota));
    if (alterou == true && mounted) {
      avisarDadosAlterados(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(mercadoApiProvider);
    final versao = ref.watch(dadosVersaoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notas enviadas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _lerNota,
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Ler nota'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: _status == null,
                  onSelected: (_) => setState(() => _status = null),
                ),
                for (final s in StatusNota.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(s.rotulo),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: PagedListView<NotaRecebida>(
              key: ValueKey('$_status|$versao|${identityHashCode(api)}'),
              fetch: (page) => api.notasRecebidas(status: _status, page: page),
              headerBuilder: (context, primeira) {
                final pendentes = primeira.meta['pendentes'];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text(
                    '${primeira.total} notas'
                    '${pendentes == null ? '' : ' • $pendentes aguardando importação'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
              itemBuilder: (context, nota, _) => _NotaTile(nota: nota, onTap: () => _abrir(nota)),
              vazio: const EmptyView(
                icon: Icons.receipt_long_outlined,
                titulo: 'Nenhuma nota aqui',
                mensagem: 'Toque em "Ler nota" para enviar o QR Code de uma nota fiscal.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotaTile extends StatelessWidget {
  const _NotaTile({required this.nota, required this.onTap});

  final NotaRecebida nota;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(nota.status.icone, color: nota.status.cor, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Etiqueta(nota.status.rotulo, cor: nota.status.cor),
                    const SizedBox(width: 6),
                    Etiqueta(nota.tipoRotulo, cor: theme.colorScheme.primary),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.chave(nota.chave),
                  style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 0.3),
                ),
                if (nota.recebidaEm != null)
                  Text(
                    'Enviada em ${AppFormatters.dataHora(nota.recebidaEm!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (nota.mensagem != null)
                  Text(
                    nota.mensagem!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: nota.status.cor),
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

/// Detalhe da chave: ver itens, copiar a chave ou mudar o status.
class _NotaSheet extends ConsumerStatefulWidget {
  const _NotaSheet({required this.nota});

  final NotaRecebida nota;

  @override
  ConsumerState<_NotaSheet> createState() => _NotaSheetState();
}

class _NotaSheetState extends ConsumerState<_NotaSheet> {
  late StatusNota _status = widget.nota.status;
  late final _mensagem = TextEditingController(text: widget.nota.mensagem ?? '');
  bool _salvando = false;

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(mercadoApiProvider)
          .atualizarNotaRecebida(widget.nota.id, status: _status, mensagem: _mensagem.text);
      if (mounted) {
        mostrarMensagem(context, 'Status atualizado.');
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _salvando = false);
        mostrarErro(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nota = widget.nota;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${nota.tipoRotulo} enviada',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  AppFormatters.chave(nota.chave),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              IconButton(
                tooltip: 'Copiar chave',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: nota.chave));
                  if (context.mounted) {
                    mostrarMensagem(context, 'Chave copiada.');
                  }
                },
              ),
            ],
          ),
          if (nota.origem != null) Text('Origem: ${nota.origem}', style: theme.textTheme.bodySmall),
          if (nota.processadaEm != null)
            Text(
              'Processada em ${AppFormatters.dataHora(nota.processadaEm!)}',
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          if (nota.status == StatusNota.importada) ...[
            FilledButton.icon(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute<void>(builder: (_) => NotaDetalheScreen(chave: nota.chave)),
                );
              },
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Ver itens da nota'),
            ),
            const SizedBox(height: 16),
          ],
          Text('Alterar status', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in StatusNota.values)
                ChoiceChip(
                  avatar: Icon(s.icone, size: 18, color: s.cor),
                  label: Text(s.rotulo),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mensagem,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Mensagem (opcional)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _salvando ? null : _salvar,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Salvar status'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ],
      ),
    );
  }
}
