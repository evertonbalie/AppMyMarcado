# MyMarcado (Android)

App Android (Flutter) que conecta na API REST do **My_mercado** e reúne as funções da aplicação web:

| Aba / tela | O que faz | Rotas da API |
|---|---|---|
| **Início** | Vendido hoje, nº de vendas, lotes vencendo, notas pendentes e atalhos | `caixa/resumo`, `estoque/vencendo`, `notas/recebidas` |
| **Produtos** | Busca por nome ou código (câmera), estoque, preço | `produtos`, `produtos/codigo/{ean}` |
| Detalhe do produto | Lotes e validade, entrada/saída/ajuste, editar preço e código de barras | `produtos/{id}`, `produtos/{id}/lotes`, `produtos/{id}/movimentacoes`, `PATCH produtos/{id}` |
| Validade | Lotes vencidos e vencendo em 7/30/60/90 dias | `estoque/vencendo` |
| **Vender (PDV)** | Carrinho por leitura contínua do código de barras ou busca, troco | `POST vendas` |
| Caixa do dia | Totais, vendas do dia, por produto, estorno e fechamento | `caixa/resumo`, `vendas`, `DELETE vendas/{id}`, `caixa/fechamento` |
| **Preços** | Menor/média/maior preço, gráfico, onde foi mais barato; histórico de compras com filtros | `precos/*`, `compras`, `notas/{chave}` |
| **Mais** | Ler nota fiscal, notas enviadas (fila), relatório, configurações | `POST notas`, `notas/recebidas`, `relatorios/produtos` |

## Primeiro uso

1. Rode a API no PC (Laragon). No celular, use o **IP do PC** no lugar de `localhost`:
   - Laravel: `http://192.168.0.10/My_mercado/laravel-api/public/api`
   - API PHP: `http://192.168.0.10/My_mercado/api`
2. Abra o app, informe o endereço e a chave e toque em **Conectar**. O app testa a conexão e a chave antes de salvar.
   - Laravel: crie um token no painel `/admin` com permissão de **leitura e escrita** (ou use `API_KEYS` do `.env`).
   - API PHP: `api_keys` do `api/config.php`.
3. Para trocar depois: **Mais › Configurações da API**.

A URL e a chave ficam no armazenamento criptografado do Android (flutter_secure_storage).

## Segurança da conexão

- HTTPS é aceito em qualquer endereço.
- HTTP só é aceito na rede local (`localhost`, `10.x`, `172.16-31.x`, `192.168.x`, `*.local`, `*.test`). A regra fica em `lib/core/config/api_settings.dart`. O Android libera HTTP (`network_security_config.xml`) e o app aplica essa restrição.
- Certificate pinning continua disponível via `--dart-define` (ver `lib/core/config/app_config.dart`).

## Notas fiscais

Ler o QR Code envia a chave para a fila (`POST /v1/notas`). A importação dos itens continua no PC (`importar.php`), por causa do captcha da SEFA. Se a nota já foi importada, o app mostra os itens na hora.

## Desenvolvimento

```bash
flutter pub get
flutter analyze
flutter test
flutter run                      # com o celular conectado
flutter build apk --release      # gera build/app/outputs/flutter-apk/app-release.apk
```

Estrutura:

```
lib/
  core/       configuração, cliente HTTP, erros, formatação, widgets comuns
  data/       MercadoApi (todas as rotas), modelos e providers (Riverpod)
  features/   home, produtos, pdv, precos, notas, nota_fiscal, relatorio, settings
```
