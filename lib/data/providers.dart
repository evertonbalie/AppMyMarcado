import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/api_settings.dart';
import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import '../core/security/secure_token_store.dart';
import 'mercado_api.dart';

/// Armazenamento seguro da URL e da chave.
final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) => SecureTokenStore());

/// Configuração da API salva no aparelho (`null` = ainda não configurado).
final settingsProvider = AsyncNotifierProvider<SettingsNotifier, ApiSettings?>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<ApiSettings?> {
  @override
  Future<ApiSettings?> build() async {
    final settings = await ref.read(secureTokenStoreProvider).readSettings();
    if (settings == null || ApiUrl.validar(settings.baseUrl) != null) {
      return null;
    }
    return settings;
  }

  Future<void> salvar(ApiSettings settings) async {
    await ref.read(secureTokenStoreProvider).saveSettings(settings);
    state = AsyncData(settings);
  }

  Future<void> desconectar() async {
    await ref.read(secureTokenStoreProvider).clear();
    state = const AsyncData(null);
  }
}

/// Cliente HTTP montado com a configuração atual.
/// É recriado automaticamente quando a configuração muda.
final apiClientProvider = Provider<ApiClient>((ref) {
  final settings = ref.watch(settingsProvider).valueOrNull;
  if (settings == null) {
    throw const AppException(AppExceptionType.unauthorized, debugMessage: 'API não configurada');
  }
  final client = ApiClient(settings: settings);
  ref.onDispose(client.close);
  return client;
});

final mercadoApiProvider = Provider<MercadoApi>((ref) => MercadoApi(ref.watch(apiClientProvider)));

/// Aumenta sempre que o app grava algo na API (venda, estoque, preço...).
/// Listas e resumos observam este número para se atualizar sozinhos.
final dadosVersaoProvider = StateProvider<int>((ref) => 0);

/// Avisa as telas que os dados mudaram.
void avisarDadosAlterados(WidgetRef ref) {
  ref.read(dadosVersaoProvider.notifier).state++;
}
