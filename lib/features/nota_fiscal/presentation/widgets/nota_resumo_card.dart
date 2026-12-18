import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/app_formatters.dart';
import '../../domain/entities/nota_fiscal.dart';

/// Cartão de destaque com os dados principais da nota.
class NotaResumoCard extends StatelessWidget {
  const NotaResumoCard({super.key, required this.nota});

  static const Color _gradientStart = Color(0xFF063D2E);
  static const Color _gradientEnd = Color(0xFF00875A);

  final NotaFiscal nota;

  @override
  Widget build(BuildContext context) {
    final chave = nota.chaveAcesso;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_gradientStart, _gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _gradientEnd.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nota.estabelecimento,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          color: Colors.white.withValues(alpha: 0.65),
                          size: 12,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            nota.dataEmissao == null
                                ? 'Data não informada'
                                : AppFormatters.dataHora(nota.dataEmissao!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Valor total',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppFormatters.moeda(nota.valorTotal),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${nota.quantidadeItens} '
                    '${nota.quantidadeItens == 1 ? 'item' : 'itens'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (chave != null && chave.isNotEmpty)
                  Expanded(
                    child: Text(
                      _formatarChave(chave),
                      maxLines: 2,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 10.5,
                        height: 1.45,
                        letterSpacing: 0.3,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      'Chave de acesso não informada',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.62), fontSize: 11),
                    ),
                  ),
                if (chave != null && chave.isNotEmpty)
                  IconButton(
                    onPressed: () => _copiarChave(context, chave),
                    tooltip: 'Copiar chave',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.copy_rounded,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copiarChave(BuildContext context, String chave) async {
    await Clipboard.setData(ClipboardData(text: chave));
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Chave copiada para a área de transferência.')));
  }

  static String _formatarChave(String chave) {
    final buffer = StringBuffer();

    for (var i = 0; i < chave.length; i += 4) {
      if (i > 0) {
        buffer.write(' ');
      }
      final end = i + 4 < chave.length ? i + 4 : chave.length;
      buffer.write(chave.substring(i, end));
    }

    return buffer.toString();
  }
}
