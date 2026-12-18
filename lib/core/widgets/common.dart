import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../errors/app_exception.dart';

/// Mostra uma mensagem rápida na parte de baixo da tela.
void mostrarMensagem(BuildContext context, String texto, {bool erro = false}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: erro ? scheme.error : null,
        duration: Duration(seconds: erro ? 5 : 3),
      ),
    );
}

/// Mostra a mensagem amigável de um erro.
void mostrarErro(BuildContext context, Object error) {
  mostrarMensagem(context, AppException.mensagemDe(error), erro: true);
}

/// Caixa de confirmação. Retorna `true` quando o usuário confirma.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String confirmar = 'Confirmar',
  bool perigoso = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: perigoso
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  minimumSize: const Size(64, 44),
                )
              : FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Abre um bottom sheet com o visual padrão do app.
Future<T?> abrirSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: child,
    ),
  );
}

/// Formatter que aceita apenas números com vírgula ou ponto decimal.
final decimalInputFormatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

/// Estado vazio com ícone, título e texto de ajuda.
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.titulo, this.mensagem, this.acao});

  final IconData icon;
  final String titulo;
  final String? mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 18),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (mensagem != null) ...[
            const SizedBox(height: 6),
            Text(
              mensagem!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
          if (acao != null) ...[const SizedBox(height: 20), acao!],
        ],
      ),
    );
  }
}

/// Cartão com borda suave, usado em todo o app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 10),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: margin,
      child: Material(
        color: color ?? scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Título de seção.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.texto, {super.key, this.trailing});

  final String texto;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Número de destaque com rótulo (ex.: "Vendido hoje  R$ 120,00").
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.rotulo,
    required this.valor,
    this.icon,
    this.cor,
    this.onTap,
  });

  final String rotulo;
  final String valor;
  final IconData? icon;
  final Color? cor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = cor ?? scheme.primary;
    return AppCard(
      margin: EdgeInsets.zero,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, color: color, size: 22), const SizedBox(height: 8)],
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rotulo,
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta colorida pequena (status, situação).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, required this.cor, this.icon});

  final String texto;
  final Color cor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: cor), const SizedBox(width: 4)],
          Text(
            texto,
            style: TextStyle(color: cor, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Campo de busca com botão de limpar e espera de digitação (debounce).
class CampoBusca extends StatefulWidget {
  const CampoBusca({
    super.key,
    required this.onChanged,
    this.hint = 'Buscar',
    this.inicial = '',
    this.trailing,
    this.autofocus = false,
  });

  final ValueChanged<String> onChanged;
  final String hint;
  final String inicial;
  final Widget? trailing;
  final bool autofocus;

  @override
  State<CampoBusca> createState() => _CampoBuscaState();
}

class _CampoBuscaState extends State<CampoBusca> {
  late final TextEditingController _controller = TextEditingController(text: widget.inicial);
  int _versao = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _agendar(String value) {
    final versao = ++_versao;
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (mounted && versao == _versao) {
        widget.onChanged(value.trim());
      }
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: _agendar,
      onSubmitted: (value) {
        _versao++;
        widget.onChanged(value.trim());
      },
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.text.isNotEmpty)
              IconButton(
                tooltip: 'Limpar',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _controller.clear();
                  _versao++;
                  widget.onChanged('');
                  setState(() {});
                },
              ),
            ?widget.trailing,
          ],
        ),
      ),
    );
  }
}

/// Botão grande de ação, usado nos atalhos.
class BotaoAtalho extends StatelessWidget {
  const BotaoAtalho({
    super.key,
    required this.icon,
    required this.rotulo,
    required this.onTap,
    this.cor,
  });

  final IconData icon;
  final String rotulo;
  final VoidCallback onTap;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = cor ?? theme.colorScheme.primary;
    return AppCard(
      margin: EdgeInsets.zero,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 10),
          Text(
            rotulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
