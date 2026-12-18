import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/usecases/extrair_codigo_fiscal.dart';

/// Bottom sheet para digitar/colar a chave de acesso de 44 dígitos.
///
/// Retorna a chave como String via Navigator.pop quando válida.
class ManualKeySheet extends StatefulWidget {
  const ManualKeySheet({super.key});

  @override
  State<ManualKeySheet> createState() => _ManualKeySheetState();
}

class _ManualKeySheetState extends State<ManualKeySheet> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    final codigo = const ExtrairCodigoFiscal().call(value);

    if (codigo == null) {
      setState(() {
        _error = 'Digite os 44 dígitos da chave de acesso.';
      });
      return;
    }

    Navigator.of(context).pop(value);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = (data?.text ?? '').replaceAll(RegExp(r'\s+'), '');
    final match = RegExp(r'\d{44}').firstMatch(text);

    if (match == null) {
      setState(() {
        _error = 'Não encontrei uma chave de 44 dígitos na área de transferência.';
      });
      return;
    }

    _controller.text = match.group(0)!;
    _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Digitar chave de acesso',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'A chave tem 44 números e fica na nota fiscal, logo abaixo do QR Code.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(44),
              ],
              maxLength: 44,
              decoration: InputDecoration(
                labelText: 'Chave de acesso',
                hintText: '00000000000000000000000000000000000000000000',
                counterText: '',
                errorText: _error,
                prefixIcon: const Icon(Icons.tag_rounded),
                suffixIcon: IconButton(
                  onPressed: _paste,
                  tooltip: 'Colar',
                  icon: const Icon(Icons.content_paste_rounded),
                ),
              ),
              onChanged: (_) {
                if (_error != null) {
                  setState(() => _error = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Enviar nota'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
