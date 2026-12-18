/// Item de uma nota fiscal.
class Produto {
  const Produto({
    required this.nome,
    required this.quantidade,
    required this.valorUnitario,
    required this.valorTotal,
  });

  final String nome;
  final double quantidade;
  final double valorUnitario;
  final double valorTotal;
}
