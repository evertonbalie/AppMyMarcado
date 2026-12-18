import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/produto.dart';
import '../../data/models/venda.dart';

/// Item no carrinho do PDV.
class ItemCarrinho {
  const ItemCarrinho({
    required this.produtoId,
    required this.nome,
    required this.precoUnitario,
    required this.quantidade,
    required this.precoCadastrado,
  });

  final int produtoId;
  final String nome;
  final double precoUnitario;
  final double quantidade;

  /// Preço de venda cadastrado no produto (para saber se foi alterado).
  final double precoCadastrado;

  double get total => precoUnitario * quantidade;

  ItemCarrinho copyWith({double? precoUnitario, double? quantidade}) => ItemCarrinho(
    produtoId: produtoId,
    nome: nome,
    precoUnitario: precoUnitario ?? this.precoUnitario,
    quantidade: quantidade ?? this.quantidade,
    precoCadastrado: precoCadastrado,
  );

  ItemVendaEnvio paraEnvio() => ItemVendaEnvio(
    produtoId: produtoId,
    quantidade: quantidade,
    // Só envia o preço quando difere do cadastrado (a API usa o cadastrado).
    precoUnitario: precoUnitario != precoCadastrado ? precoUnitario : null,
  );
}

/// Carrinho do PDV. Fica guardado enquanto o app estiver aberto,
/// mesmo trocando de aba.
final carrinhoProvider = NotifierProvider<CarrinhoNotifier, List<ItemCarrinho>>(
  CarrinhoNotifier.new,
);

class CarrinhoNotifier extends Notifier<List<ItemCarrinho>> {
  @override
  List<ItemCarrinho> build() => const [];

  /// Adiciona o produto (ou soma 1 se já estiver no carrinho).
  void adicionar(ProdutoInfo produto, {double? preco, double quantidade = 1}) {
    final index = state.indexWhere((i) => i.produtoId == produto.id);
    if (index >= 0) {
      final atual = state[index];
      state = [
        for (var i = 0; i < state.length; i++)
          if (i == index) atual.copyWith(quantidade: atual.quantidade + quantidade) else state[i],
      ];
      return;
    }
    state = [
      ...state,
      ItemCarrinho(
        produtoId: produto.id,
        nome: produto.nome,
        precoUnitario: preco ?? produto.precoVenda,
        quantidade: quantidade,
        precoCadastrado: produto.precoVenda,
      ),
    ];
  }

  void alterarQuantidade(int produtoId, double quantidade) {
    if (quantidade <= 0) {
      remover(produtoId);
      return;
    }
    state = [
      for (final item in state)
        if (item.produtoId == produtoId) item.copyWith(quantidade: quantidade) else item,
    ];
  }

  void alterarPreco(int produtoId, double preco) {
    state = [
      for (final item in state)
        if (item.produtoId == produtoId) item.copyWith(precoUnitario: preco) else item,
    ];
  }

  void remover(int produtoId) {
    state = state.where((i) => i.produtoId != produtoId).toList();
  }

  /// Recoloca um item removido (botão "Desfazer").
  void restaurar(ItemCarrinho item, int posicao) {
    final lista = [...state]..insert(posicao.clamp(0, state.length), item);
    state = lista;
  }

  void limpar() => state = const [];
}

double totalCarrinho(List<ItemCarrinho> itens) => itens.fold(0, (soma, i) => soma + i.total);
