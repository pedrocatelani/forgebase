# 05 · Sincronização com a DoK: correção e feedback

Status: **aprovado para implementação**
Branch: `feat/redesign-card-deck-about`

## Objetivo

1. Fazer o botão **Sincronizar com DoK** (`/edituser`) realmente atualizar os decks do usuário quando o SAS ou outras estatísticas mudam na DoK.
2. Dar ao usuário um feedback claro: progresso durante a sincronização e um resumo do que mudou no final, com mensagens de erro específicas.

## Diagnóstico

Fonte da API: código do DoK (`Novalaina/decks-of-keyforge`, `PublicApiEndpoints.kt`, `PublicApiService.kt`, `DeckSearchResult.kt`).

- `GET v1/my-decks?page=N` devolve só os decks **owned** da conta, 100 por página, com o mesmo formato de deck do `v3/decks/{id}` (`item.deck`). A paginação atual (de 0 até receber lista vazia) está correta; o app passa a parar também quando a página vem com menos de 100 decks, economizando uma requisição.
- Limite: **25 requisições por minuto por API Key** (o contador zera a cada minuto). Acima disso, HTTP 429. Chave inexistente: HTTP 401.

Problemas encontrados no app:

| # | Problema | Efeito |
|---|---|---|
| 1 | `saveOrUpdateDeck` só regrava o deck quando `lastSasUpdate` muda. Esse campo é uma **data** (dia) da última atualização do deck na DoK e é **omitido** quando nulo (`@JsonInclude(NON_NULL)`); nesse caso os dois lados viram `0` e nunca diferem | Mudanças de SAS/AERC/percentil não chegam ao app: a sincronização diz "Decks sincronizados!" e nada muda. **Causa principal** |
| 2 | Nenhum `try/catch` em `syncDoK`/`importDoKDecks`/gravações. Qualquer exceção (rede, parse, Firestore) deixa o diálogo de "Sincronizando..." aberto para sempre (`barrierDismissible: false`) | App parece travado |
| 3 | Uma query `where vaulId ==` sequencial por deck | Lento com muitos decks, só com um spinner sem progresso |
| 4 | Decks com formato antigo (sem `owner_name` ou sem os campos novos das cartas da spec 04) nunca são regravados pela sincronização | Dados antigos permanecem |
| 5 | Erros genéricos ("Verifique a API e a internet") e nenhum resumo do que foi feito | Usuário não sabe se funcionou |
| 6 | `context` usado depois de `await` sem checar `mounted`; botão aceita toque duplo | Guardrails da seção 8 do contexto |

## Mudanças

### 1. `DoKApi.importDoKDecks` (`lib/utils/dok_api.dart`)

- Assinatura: `Future<Map<dynamic, dynamic>> importDoKDecks(String apiKey, {void Function(int decksFetched)? onPage})`. Chama `onPage` após cada página com o total acumulado.
- Timeout de 30 s por requisição.
- Qualquer exceção (rede, timeout, JSON inválido, `FormatException` do `deckParse`) retorna `{"status": 0}` (0 = falha de rede/resposta inválida). Status HTTP diferente de 200 retorna `{"status": <código>}` como hoje.
- Ignorar itens cujo `deck` não seja um `Map` ou não tenha `keyforgeId` String com 36 caracteres.

### 2. Sincronização (`lib/utils/_firebase_collections.dart`)

- Nova classe `DeckSyncResult` (mesmo arquivo): `status` (int, 200 em sucesso), `added`, `claimed`, `updated`, `unchanged`, `failed` (ints) e `ownedByOthers` (`List<String>` com os nomes). Getter `total`.
- `syncDoK(String userEmail, {void Function(int done, int total)? onProgress, void Function(int decksFetched)? onFetch})` → `Future<DeckSyncResult>`. **Sem `BuildContext`**: a UI decide o que mostrar.
  - `getApiKey` e `importDoKDecks` dentro de `try/catch`; falha → `status` 0 ou o HTTP da DoK.
  - Para cada deck, lê `decks/{vaulId}` com `doc(id).get()` (em vez da query) e decide:
    - não existe → `insertDeck` → `added`;
    - `user_email == ''` → `insertDeck` → `claimed`;
    - outro dono → `ownedByOthers`;
    - do usuário e `_needsUpdate(onDb, fresh)` → `insertDeck` → `updated`;
    - senão → `unchanged`.
  - Processa em blocos de 10 decks em paralelo (`Future.wait`). Cada deck tem `try/catch` próprio: erro → `failed`, sem interromper os demais. Chama `onProgress(done, total)` após cada deck.
- `_needsUpdate`: true se qualquer um destes campos difere (comparação numérica com `==` funciona entre int e double em Dart): `name`, `lastSasUpdate`, `sas`, `aerc`, `synergy`, `antiSynergy`, `sasPercentile`, `expectedAember`, `aemberControl`, `creatureControl`, `efficiency`, `recursion`, `effectivePower`, `creatureProtection`, `disruption`, `other`; ou se o deck salvo não tem `owner_name`; ou se alguma carta salva em `houses[].cards[]` não tem a chave `rarity` (formato anterior à spec 04).
- Remover `saveOrUpdateDeck` (só era usado pela sincronização) e as chaves de tradução que ficarem sem uso (conferir com grep em `lib/` antes de remover).
- Regras de posse da seção 5 do contexto continuam iguais; nenhuma mudança em `firestore.rules`.

### 3. UI (`lib/pages/edituser.dart`)

- Remover o `AlertDialog` bloqueante de "Sincronizando...".
- Estado `_isSyncing` (guarda contra toque duplo, `onPressed: null` enquanto sincroniza) e um `ValueNotifier<String?>` (ou campo + `setState`) com o texto de progresso.
- Enquanto sincroniza, o botão mostra um `CircularProgressIndicator` pequeno (18 px, `strokeWidth: 2`) no lugar do ícone e o texto de progresso:
  - buscando: `EDIT_USER.SYNC_FETCHING` ("Buscando decks na DoK… ({count})");
  - gravando: `EDIT_USER.SYNC_PROGRESS` ("Atualizando decks {done}/{total}").
- No final (checar `mounted`):
  - **sucesso**: `AlertDialog` com título `EDIT_USER.SYNC_DONE_TITLE` e uma linha por contador > 0, cada uma com ícone: novos (`Icons.add_circle_outline`), reivindicados (`Icons.inventory_2_outlined`), atualizados (`Icons.sync`), sem mudanças (`Icons.check_circle_outline`), com outro dono (`Icons.block`, seguido da lista de nomes), falhas (`Icons.error_outline`). Se `total == 0`: texto `EDIT_USER.SYNC_NO_DECKS`. Botão `COMMON.CLOSE`.
  - **erro**: `SnackBar` com mensagem por status: 401 → `SYNC_ERROR_API_KEY`; 429 → `SYNC_ERROR_RATE_LIMIT`; 0 → `SYNC_ERROR_NETWORK`; outro → `SYNC_ERROR_STATUS` com `{status}`.
- Visual do botão igual ao atual (transparente, altura 60).

### 4. Traduções (`pt-BR`, `en`, `es`, seção `EDIT_USER`, manter BOM)

| Chave | pt-BR |
|---|---|
| `SYNC_FETCHING` | Buscando decks na DoK… ({count}) |
| `SYNC_PROGRESS` | Atualizando decks {done}/{total} |
| `SYNC_DONE_TITLE` | Sincronização concluída |
| `SYNC_ADDED` | {count} novo(s) |
| `SYNC_CLAIMED` | {count} abandonado(s) reivindicado(s) |
| `SYNC_UPDATED` | {count} atualizado(s) |
| `SYNC_UNCHANGED` | {count} sem mudanças |
| `SYNC_OWNED_BY_OTHERS` | {count} com outro dono |
| `SYNC_FAILED` | {count} com erro ao gravar |
| `SYNC_NO_DECKS` | Nenhum deck encontrado na sua conta da DoK. |
| `SYNC_ERROR_API_KEY` | API Key da DoK inválida. Confira a chave acima. |
| `SYNC_ERROR_RATE_LIMIT` | Limite de requisições da DoK atingido. Tente de novo em 1 minuto. |
| `SYNC_ERROR_NETWORK` | Não foi possível falar com a DoK. Verifique sua internet. |
| `SYNC_ERROR_STATUS` | Erro na DoK (status {status}). |

`SYNCING_DECKS` pode ser removida se ficar sem uso.

### 5. Contexto (`specs/00-project-context.md`)

- Seção 6: limite de 25 req/min por API Key, paginação de 100, 401/429.
- Seção 7, fluxo 4: nova lógica (`doc.get`, `_needsUpdate`, resumo).
- Débito 15: a sincronização também regrava decks no formato antigo.

## Como testar

1. Conta com decks na DoK, API Key válida: sincronizar → progresso no botão → resumo com contadores.
2. No Firestore, alterar o `sas` de um deck próprio e sincronizar → resumo mostra "1 atualizado" e o valor volta ao da DoK.
3. Sincronizar de novo sem mudanças → "N sem mudanças" (pode haver atualizados se o percentil mudou na DoK).
4. API Key inválida → SnackBar de API Key. Modo avião → SnackBar de rede, botão volta ao normal.
5. Tocar várias vezes no botão durante a sincronização → só uma execução.
6. `flutter analyze` e `flutter test` sem erros.
