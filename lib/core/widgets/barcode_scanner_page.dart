import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Lê códigos de barras de produtos (EAN-13, EAN-8, UPC, Code 128).
///
/// - Modo simples: devolve o código lido com `Navigator.pop`.
/// - Modo contínuo ([onCodigo] informado): continua aberto e chama
///   [onCodigo] a cada leitura; o texto retornado aparece na tela.
class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key, this.titulo = 'Ler código de barras', this.onCodigo});

  final String titulo;
  final Future<String?> Function(String codigo)? onCodigo;

  /// Abre o leitor e retorna o código lido (ou `null`).
  static Future<String?> ler(BuildContext context, {String titulo = 'Ler código de barras'}) {
    return Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => BarcodeScannerPage(titulo: titulo)));
  }

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
    ],
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 400,
  );

  String? _ultimo;
  DateTime? _ultimoEm;
  bool _ocupado = false;
  String? _aviso;
  bool _finalizado = false;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _aoDetectar(BarcodeCapture capture) async {
    if (_ocupado || _finalizado) {
      return;
    }
    final codigo = capture.barcodes
        .map((b) => b.rawValue?.trim())
        .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
    if (codigo == null) {
      return;
    }

    final agora = DateTime.now();
    final repetido =
        codigo == _ultimo &&
        _ultimoEm != null &&
        agora.difference(_ultimoEm!) < const Duration(milliseconds: 2500);
    if (repetido) {
      return;
    }
    _ultimo = codigo;
    _ultimoEm = agora;
    unawaited(HapticFeedback.mediumImpact());

    final onCodigo = widget.onCodigo;
    if (onCodigo == null) {
      _finalizado = true;
      Navigator.of(context).pop(codigo);
      return;
    }

    setState(() => _ocupado = true);
    final aviso = await onCodigo(codigo);
    if (!mounted) {
      return;
    }
    setState(() {
      _ocupado = false;
      _aviso = aviso;
    });
  }

  @override
  Widget build(BuildContext context) {
    final continuo = widget.onCodigo != null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.titulo, style: const TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            tooltip: 'Lanterna',
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _aoDetectar,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'Permita o uso da câmera nas configurações do Android '
                            'para ler códigos de barras.'
                      : 'Não foi possível abrir a câmera.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 290,
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF6EF2B7), width: 3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              minimum: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _ocupado
                          ? 'Buscando produto...'
                          : (_aviso ?? 'Aponte a câmera para o código de barras'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (continuo) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Concluir'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                          ),
                        ),
                      ),
                    ],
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
