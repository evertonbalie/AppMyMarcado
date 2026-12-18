import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/api_settings.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/common.dart';
import '../../data/mercado_api.dart';
import '../../data/providers.dart';

/// Endereço e chave da API. No primeiro acesso é a tela inicial do app.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.primeiroAcesso = false});

  final bool primeiroAcesso;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

enum _Teste { nenhum, testando, ok, falhou }

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _url = TextEditingController();
  final _chave = TextEditingController();
  bool _mostrarChave = false;
  bool _salvando = false;
  _Teste _teste = _Teste.nenhum;
  String? _mensagemTeste;
  String? _erroUrl;

  @override
  void initState() {
    super.initState();
    final atual = ref.read(settingsProvider).valueOrNull;
    _url.text = atual?.baseUrl ?? AppConfig.apiBaseUrlSugerida;
    _chave.text = atual?.apiKey ?? '';
  }

  @override
  void dispose() {
    _url.dispose();
    _chave.dispose();
    super.dispose();
  }

  ApiSettings? _lerCampos() {
    final url = ApiUrl.normalizar(_url.text);
    final erro = ApiUrl.validar(url);
    setState(() => _erroUrl = erro);
    if (erro != null) {
      return null;
    }
    if (_chave.text.trim().isEmpty) {
      mostrarMensagem(context, 'Informe a chave da API.', erro: true);
      return null;
    }
    _url.text = url;
    return ApiSettings(baseUrl: url, apiKey: _chave.text.trim());
  }

  /// Testa a conexão (health) e a chave (rota autenticada).
  Future<bool> _testar(ApiSettings settings) async {
    setState(() {
      _teste = _Teste.testando;
      _mensagemTeste = null;
    });

    final client = ApiClient(settings: settings);
    try {
      final api = MercadoApi(client);
      await api.health();
      final produtos = await api.produtos(perPage: 1);
      if (!mounted) {
        return false;
      }
      setState(() {
        _teste = _Teste.ok;
        _mensagemTeste = 'Conectado! ${produtos.total} produtos cadastrados.';
      });
      return true;
    } catch (error) {
      if (!mounted) {
        return false;
      }
      setState(() {
        _teste = _Teste.falhou;
        _mensagemTeste = AppException.mensagemDe(error);
      });
      return false;
    } finally {
      client.close();
    }
  }

  Future<void> _aoTestar() async {
    final settings = _lerCampos();
    if (settings != null) {
      await _testar(settings);
    }
  }

  Future<void> _aoSalvar() async {
    FocusScope.of(context).unfocus();
    final settings = _lerCampos();
    if (settings == null) {
      return;
    }

    setState(() => _salvando = true);
    var ok = await _testar(settings);
    if (!mounted) {
      return;
    }
    if (!ok) {
      ok = await confirmar(
        context,
        titulo: 'Salvar mesmo assim?',
        mensagem:
            'Não foi possível confirmar a conexão. Você pode salvar e tentar '
            'de novo quando o servidor estiver disponível.',
        confirmar: 'Salvar',
      );
    }
    if (ok) {
      await ref.read(settingsProvider.notifier).salvar(settings);
      if (mounted && !widget.primeiroAcesso) {
        mostrarMensagem(context, 'Configuração salva.');
        Navigator.of(context).pop();
      }
    }
    if (mounted) {
      setState(() => _salvando = false);
    }
  }

  Future<void> _desconectar() async {
    final ok = await confirmar(
      context,
      titulo: 'Desconectar?',
      mensagem: 'O endereço e a chave da API serão apagados deste aparelho.',
      confirmar: 'Desconectar',
      perigoso: true,
    );
    if (!ok || !mounted) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    await ref.read(settingsProvider.notifier).desconectar();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.primeiroAcesso ? 'Bem-vindo ao MyMarcado' : 'Configurações da API'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (widget.primeiroAcesso) ...[
              Text(
                'Conecte o app ao seu sistema My_mercado.',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Informe o endereço da API e a chave de acesso. '
                'Você só precisa fazer isso uma vez.',
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
            ],
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Endereço da API',
                hintText: AppConfig.exemploUrl,
                prefixIcon: const Icon(Icons.dns_outlined),
                errorText: _erroUrl,
                errorMaxLines: 3,
              ),
              onChanged: (_) => setState(() {
                _erroUrl = null;
                _teste = _Teste.nenhum;
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _chave,
              obscureText: !_mostrarChave,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Chave da API (X-API-Key)',
                prefixIcon: const Icon(Icons.key_rounded),
                suffixIcon: IconButton(
                  tooltip: _mostrarChave ? 'Esconder' : 'Mostrar',
                  onPressed: () => setState(() => _mostrarChave = !_mostrarChave),
                  icon: Icon(_mostrarChave ? Icons.visibility_off : Icons.visibility),
                ),
              ),
              onChanged: (_) => setState(() => _teste = _Teste.nenhum),
              onSubmitted: (_) => _aoSalvar(),
            ),
            const SizedBox(height: 16),
            if (_teste != _Teste.nenhum) _ResultadoTeste(teste: _teste, mensagem: _mensagemTeste),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _teste == _Teste.testando ? null : _aoTestar,
              icon: const Icon(Icons.network_check_rounded),
              label: const Text('Testar conexão'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _salvando ? null : _aoSalvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(widget.primeiroAcesso ? 'Conectar' : 'Salvar'),
            ),
            const SizedBox(height: 28),
            AppCard(
              color: scheme.surfaceContainerLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.help_outline_rounded, color: scheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Como preencher',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _Dica(
                    'No celular, troque "localhost" pelo IP do computador '
                    '(veja com o comando ipconfig no PC).',
                  ),
                  const _Dica(
                    'Laravel no Laragon: http://IP-DO-PC/My_mercado/laravel-api/public/api',
                  ),
                  const _Dica('API PHP: http://IP-DO-PC/My_mercado/api'),
                  const _Dica(
                    'Chave no Laravel: crie um token no painel /admin com permissão '
                    'de leitura e escrita (ou use API_KEYS do .env).',
                  ),
                  const _Dica('Chave na API PHP: api_keys do arquivo api/config.php.'),
                  const _Dica(
                    'Sem HTTPS, o app só aceita endereços da rede local. O celular '
                    'precisa estar no mesmo Wi-Fi do computador.',
                  ),
                ],
              ),
            ),
            if (!widget.primeiroAcesso) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _desconectar,
                icon: Icon(Icons.logout_rounded, color: scheme.error),
                label: Text('Desconectar deste aparelho', style: TextStyle(color: scheme.error)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultadoTeste extends StatelessWidget {
  const _ResultadoTeste({required this.teste, required this.mensagem});

  final _Teste teste;
  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (teste == _Teste.testando) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Text('Testando conexão...'),
          ],
        ),
      );
    }
    final ok = teste == _Teste.ok;
    final cor = ok ? Colors.green.shade700 : scheme.error;
    return AppCard(
      color: cor.withValues(alpha: 0.08),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, color: cor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(mensagem ?? '', style: TextStyle(color: cor)),
          ),
        ],
      ),
    );
  }
}

class _Dica extends StatelessWidget {
  const _Dica(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(texto, style: theme.textTheme.bodySmall?.copyWith(height: 1.45))),
        ],
      ),
    );
  }
}
