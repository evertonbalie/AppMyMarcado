import 'package:flutter/material.dart';

import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/produto.dart';

/// Cor e ícone de cada situação de validade.
extension SituacaoVisual on SituacaoLote {
  Color get cor => switch (this) {
    SituacaoLote.vencido => const Color(0xFFC62828),
    SituacaoLote.vence30 => const Color(0xFFE65100),
    SituacaoLote.vence60 => const Color(0xFFB7791F),
    SituacaoLote.vence90 => const Color(0xFF1565C0),
    SituacaoLote.ok => const Color(0xFF2E7D32),
    SituacaoLote.semValidade => const Color(0xFF607D8B),
  };

  IconData get icone => switch (this) {
    SituacaoLote.vencido => Icons.dangerous_rounded,
    SituacaoLote.vence30 => Icons.warning_amber_rounded,
    SituacaoLote.vence60 || SituacaoLote.vence90 => Icons.schedule_rounded,
    SituacaoLote.ok => Icons.check_circle_rounded,
    SituacaoLote.semValidade => Icons.all_inclusive_rounded,
  };
}

/// Texto curto sobre o prazo: "Venceu há 3 dias", "Vence hoje", "Vence em 12 dias".
String textoPrazo(int? dias) {
  if (dias == null) {
    return 'Sem validade';
  }
  if (dias < 0) {
    final n = -dias;
    return 'Venceu há $n ${n == 1 ? 'dia' : 'dias'}';
  }
  if (dias == 0) {
    return 'Vence hoje';
  }
  return 'Vence em $dias ${dias == 1 ? 'dia' : 'dias'}';
}

/// Cor do estoque: vermelho se zerado/negativo, laranja se baixo.
Color corEstoque(BuildContext context, double estoque) {
  if (estoque <= 0) {
    return Theme.of(context).colorScheme.error;
  }
  if (estoque < 3) {
    return const Color(0xFFE65100);
  }
  return const Color(0xFF2E7D32);
}

/// Linha de produto usada nas listas.
class ProdutoTile extends StatelessWidget {
  const ProdutoTile({super.key, required this.produto, required this.onTap});

  final ProdutoInfo produto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final estoqueCor = corEstoque(context, produto.estoqueTotal);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produto.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.qr_code_2_rounded, size: 14, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      produto.codigoBarras ?? 'Sem código de barras',
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                produto.precoVenda > 0 ? AppFormatters.moeda(produto.precoVenda) : 'Sem preço',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: produto.precoVenda > 0 ? null : scheme.error,
                ),
              ),
              const SizedBox(height: 4),
              Etiqueta(
                'Estoque ${AppFormatters.quantidade(produto.estoqueTotal)}',
                cor: estoqueCor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
