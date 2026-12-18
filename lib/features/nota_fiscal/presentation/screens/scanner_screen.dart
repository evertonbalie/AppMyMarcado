import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/codigo_fiscal.dart';
import '../providers/nota_fiscal_providers.dart';
import '../widgets/manual_key_sheet.dart';
import '../widgets/scanner_overlay.dart';
import 'resultado_nota_screen.dart';

enum _CameraPermission { checking, granted, denied, permanentlyDenied }

/// Tela inicial: câmera em tela cheia, máscara, lanterna e entrada manual.
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> with WidgetsBindingObserver {
  static const Duration _readCooldown = Duration(seconds: 3);
  static const Duration _invalidWarningCooldown = Duration(seconds: 3);

  late final MobileScannerController _controller;

  _CameraPermission _permission = _CameraPermission.checking;
  bool _processing = false;
  bool _checkingPermission = false;
  bool _returningFromSettings = false;

  String? _lastCode;
  DateTime? _lastReadAt;
  DateTime? _lastInvalidWarningAt;

  @override
  void initState() {
    super.initState();

    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode, BarcodeFormat.code128],
      detectionSpeed: DetectionSpeed.noDuplicates,
      detectionTimeoutMs: 500,
      autoStart: false,
      torchEnabled: false,
      facing: CameraFacing.back,
    );

    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestCameraPermission();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_returningFromSettings) {
          _returningFromSettings = false;
          unawaited(_requestCameraPermission());
          return;
        }

        final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
        if (_permission == _CameraPermission.granted && !_processing && isCurrentRoute) {
          unawaited(_startScanner());
        }

      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        unawaited(_stopScanner());
    }
  }

  Future<void> _requestCameraPermission() async {
    if (_checkingPermission) {
      return;
    }

    _checkingPermission = true;
    try {
      var status = await Permission.camera.status;
      if (!mounted) {
        return;
      }

      if (status.isGranted) {
        setState(() => _permission = _CameraPermission.granted);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _startScanner();
        });
        return;
      }

      if (status.isPermanentlyDenied) {
        setState(() => _permission = _CameraPermission.permanentlyDenied);
        return;
      }

      status = await Permission.camera.request();
      if (!mounted) {
        return;
      }

      if (status.isGranted) {
        setState(() => _permission = _CameraPermission.granted);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _startScanner();
        });
      } else if (status.isPermanentlyDenied) {
        setState(() => _permission = _CameraPermission.permanentlyDenied);
      } else {
        setState(() => _permission = _CameraPermission.denied);
      }
    } finally {
      _checkingPermission = false;
    }
  }

  Future<void> _startScanner() async {
    if (!mounted || _permission != _CameraPermission.granted) {
      return;
    }

    try {
      if (!_controller.value.isRunning && !_controller.value.isStarting) {
        await _controller.start();
      }
    } on MobileScannerException {
      // O errorBuilder do MobileScanner exibe a mensagem amigável.
    } catch (_) {
      // Evita que uma falha de plataforma derrube a tela.
    }
  }

  Future<void> _stopScanner() async {
    try {
      await _controller.stop();
    } catch (_) {
      // A câmera pode ainda não ter sido inicializada.
    }
  }

  Future<void> _retryCamera() async {
    await _stopScanner();
    await _startScanner();
  }

  Future<void> _openSettings() async {
    _returningFromSettings = true;
    final opened = await openAppSettings();

    if (!opened) {
      _returningFromSettings = false;
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
    } catch (_) {
      // Lanterna indisponível ou câmera ainda inicializando.
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing || _permission != _CameraPermission.granted) {
      return;
    }

    final raw = _firstReadableValue(capture);
    if (raw == null) {
      return;
    }

    final now = DateTime.now();
    final isRepeatedTooSoon =
        _lastCode == raw && _lastReadAt != null && now.difference(_lastReadAt!) < _readCooldown;

    if (isRepeatedTooSoon) {
      return;
    }

    final codigo = ref.read(extrairCodigoFiscalProvider)(raw);
    if (codigo == null) {
      _warnInvalidCode();
      return;
    }

    _lastCode = raw;
    _lastReadAt = now;
    await _processCode(codigo);
  }

  String? _firstReadableValue(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  void _warnInvalidCode() {
    final now = DateTime.now();
    if (_lastInvalidWarningAt != null &&
        now.difference(_lastInvalidWarningAt!) < _invalidWarningCooldown) {
      return;
    }

    _lastInvalidWarningAt = now;
    unawaited(HapticFeedback.selectionClick());

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Código não reconhecido. Aponte para o QR Code ou código de '
            'barras da nota fiscal.',
          ),
        ),
      );
  }

  Future<void> _openManualEntry() async {
    if (_processing) {
      return;
    }

    // Evita que a câmera continue lendo códigos atrás do bottom sheet.
    await _stopScanner();
    if (!mounted) {
      return;
    }

    final raw = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => const ManualKeySheet(),
    );

    if (!mounted) {
      return;
    }

    if (raw == null) {
      await _startScanner();
      return;
    }

    final codigo = ref.read(extrairCodigoFiscalProvider)(raw);
    if (codigo == null) {
      _warnInvalidCode();
      await _startScanner();
      return;
    }

    _lastCode = raw;
    _lastReadAt = DateTime.now();
    await _processCode(codigo);
  }

  Future<void> _processCode(CodigoFiscal codigo) async {
    if (_processing) {
      return;
    }

    setState(() => _processing = true);
    unawaited(HapticFeedback.mediumImpact());
    await _stopScanner();

    if (!mounted) {
      return;
    }

    await Navigator.of(context).push<void>(_buildResultRoute(codigo));

    if (!mounted) {
      return;
    }

    // Pequeno cooldown ao voltar, para não reler o mesmo código que ainda
    // pode estar na frente da câmera.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) {
      return;
    }

    setState(() => _processing = false);
    _lastReadAt = DateTime.now();
    await _startScanner();
  }

  Route<void> _buildResultRoute(CodigoFiscal codigo) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) {
        return ResultadoNotaScreen(codigo: codigo);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: ValueListenableBuilder<MobileScannerState>(
          valueListenable: _controller,
          builder: (context, scannerState, _) {
            final cameraHasError = scannerState.error != null;
            final cameraVisible = _permission == _CameraPermission.granted && !cameraHasError;

            return Stack(
              fit: StackFit.expand,
              children: [
                if (_permission == _CameraPermission.granted)
                  MobileScanner(
                    controller: _controller,
                    useAppLifecycleState: false,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) {
                      return _CameraErrorView(
                        onRetry: _retryCamera,
                        onManualEntry: _openManualEntry,
                      );
                    },
                  )
                else
                  _PermissionView(
                    permission: _permission,
                    onRequest: _requestCameraPermission,
                    onOpenSettings: _openSettings,
                    onManualEntry: _openManualEntry,
                  ),
                if (cameraVisible) ScannerOverlay(scanning: !_processing),
                const _ScannerTopBar(),
                if (cameraVisible)
                  _ScannerBottomControls(
                    controller: _controller,
                    processing: _processing,
                    onToggleTorch: _toggleTorch,
                    onManualEntry: _openManualEntry,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ScannerTopBar extends StatelessWidget {
  const _ScannerTopBar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Navigator.of(context).canPop()
                  ? IconButton(
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    )
                  : const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MyMarcado',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                Text('Ler nota fiscal', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: const Text(
                'NFC-e • NF-e',
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerBottomControls extends StatelessWidget {
  const _ScannerBottomControls({
    required this.controller,
    required this.processing,
    required this.onToggleTorch,
    required this.onManualEntry,
  });

  final MobileScannerController controller;
  final bool processing;
  final VoidCallback onToggleTorch;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Aponte para o QR Code ou código de barras',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'A leitura é automática',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: controller,
                    builder: (context, scannerState, _) {
                      final torchState = scannerState.torchState;
                      final isOn = torchState == TorchState.on;
                      return _RoundControlButton(
                        icon: isOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        tooltip: isOn ? 'Desligar lanterna' : 'Ligar lanterna',
                        active: isOn,
                        onPressed: torchState == TorchState.unavailable ? null : onToggleTorch,
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: processing ? null : onManualEntry,
                        icon: const Icon(Icons.keyboard_alt_outlined, size: 22),
                        label: const Text('Digitar chave'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black87,
                          disabledBackgroundColor: Colors.white.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Colors.amber;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? accent.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: active ? accent.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(
              icon,
              color: onPressed == null ? Colors.white30 : (active ? accent : Colors.white),
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionView extends StatelessWidget {
  const _PermissionView({
    required this.permission,
    required this.onRequest,
    required this.onOpenSettings,
    required this.onManualEntry,
  });

  final _CameraPermission permission;
  final VoidCallback onRequest;
  final VoidCallback onOpenSettings;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    if (permission == _CameraPermission.checking) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    final isPermanentlyDenied = permission == _CameraPermission.permanentlyDenied;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: const Icon(Icons.no_photography_outlined, color: Colors.white, size: 38),
              ),
              const SizedBox(height: 24),
              const Text(
                'Acesso à câmera',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Text(
                isPermanentlyDenied
                    ? 'A permissão da câmera está bloqueada. Ative o acesso '
                          'nas configurações do Android para escanear notas.'
                    : 'Precisamos da câmera para ler o QR Code ou o código '
                          'de barras da sua nota fiscal.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isPermanentlyDenied ? onOpenSettings : onRequest,
                  icon: Icon(
                    isPermanentlyDenied ? Icons.settings_rounded : Icons.camera_alt_rounded,
                  ),
                  label: Text(isPermanentlyDenied ? 'Abrir configurações' : 'Permitir câmera'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onManualEntry,
                icon: const Icon(Icons.keyboard_alt_outlined),
                label: const Text('Digitar chave manualmente'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraErrorView extends StatelessWidget {
  const _CameraErrorView({required this.onRetry, required this.onManualEntry});

  final VoidCallback onRetry;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 56),
              const SizedBox(height: 20),
              const Text(
                'Não foi possível iniciar a câmera',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Feche outros aplicativos que possam estar usando a câmera '
                'e tente novamente.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar novamente'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onManualEntry,
                icon: const Icon(Icons.keyboard_alt_outlined),
                label: const Text('Digitar chave manualmente'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
