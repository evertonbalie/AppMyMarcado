import 'package:flutter/material.dart';

import '../../data/models/pagina.dart';
import '../errors/app_exception.dart';
import 'app_error_view.dart';
import 'common.dart';

/// Lista com carregamento por páginas, "puxar para atualizar",
/// estado vazio e estado de erro.
///
/// Para refazer a busca com novos filtros, troque a `key` do widget.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    required this.vazio,
    this.headerBuilder,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 96),
  });

  final Future<Pagina<T>> Function(int page) fetch;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Exibido quando não há itens.
  final Widget vazio;

  /// Cabeçalho opcional, que recebe a primeira página (para totais/resumos).
  final Widget Function(BuildContext context, Pagina<T> primeira)? headerBuilder;
  final EdgeInsets padding;

  @override
  State<PagedListView<T>> createState() => PagedListViewState<T>();
}

class PagedListViewState<T> extends State<PagedListView<T>> {
  final ScrollController _scroll = ScrollController();
  final List<T> _itens = [];

  Pagina<T>? _primeira;
  int _pagina = 0;
  bool _temMais = true;
  bool _carregando = false;
  Object? _erro;
  int _geracao = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_aoRolar);
    _carregarMais();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Recarrega desde a primeira página.
  Future<void> recarregar() async {
    _geracao++;
    setState(() {
      _itens.clear();
      _primeira = null;
      _pagina = 0;
      _temMais = true;
      _carregando = false;
      _erro = null;
    });
    await _carregarMais();
  }

  void _aoRolar() {
    if (_scroll.position.extentAfter < 400) {
      _carregarMais();
    }
  }

  Future<void> _carregarMais() async {
    if (_carregando || !_temMais) {
      return;
    }
    final geracao = _geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final pagina = await widget.fetch(_pagina + 1);
      if (!mounted || geracao != _geracao) {
        return;
      }
      setState(() {
        _primeira ??= pagina;
        _pagina = pagina.page;
        _itens.addAll(pagina.itens);
        _temMais = pagina.temMais && pagina.itens.isNotEmpty;
        _carregando = false;
      });
    } catch (error) {
      if (!mounted || geracao != _geracao) {
        return;
      }
      setState(() {
        _erro = error;
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_primeira == null && _erro != null) {
      return AppErrorView(error: _erro, onRetry: recarregar);
    }
    if (_primeira == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final header = widget.headerBuilder?.call(context, _primeira!);
    final extra = (_carregando || _erro != null || _temMais) ? 1 : 0;

    return RefreshIndicator(
      onRefresh: recarregar,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: widget.padding,
        itemCount: (header == null ? 0 : 1) + (_itens.isEmpty ? 1 : _itens.length + extra),
        itemBuilder: (context, index) {
          if (header != null) {
            if (index == 0) {
              return header;
            }
            index--;
          }
          if (_itens.isEmpty) {
            return widget.vazio;
          }
          if (index < _itens.length) {
            return widget.itemBuilder(context, _itens[index], index);
          }
          if (_erro != null) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(AppException.mensagemDe(_erro), textAlign: TextAlign.center),
                  TextButton(onPressed: _carregarMais, child: const Text('Tentar novamente')),
                ],
              ),
            );
          }
          // Carrega a próxima página quando o fim da lista aparece.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _carregarMais();
            }
          });
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

/// Atalho para o estado vazio padrão das listas.
class ListaVazia extends StatelessWidget {
  const ListaVazia({super.key, required this.icon, required this.titulo, this.mensagem});

  final IconData icon;
  final String titulo;
  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    return EmptyView(icon: icon, titulo: titulo, mensagem: mensagem);
  }
}
