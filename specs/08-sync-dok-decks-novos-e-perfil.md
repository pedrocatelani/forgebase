# 08 · Sincronização com a DoK: decks novos, importação automática e perfil

Status: **aprovado para implementação**
Branch: `feat/dok-sync-owned-decks`
Trello: [Re-ajuste sync decks e rework perfil](https://trello.com/c/RWdbkrYD/35-re-ajuste-sync-decks-e-rework-peril)
Protótipo: [ForgeBase — Sync DoK e tela de usuário](https://claude.ai/artifact/LNYdvyGGJEQC4qtPiCUJkF)

## Objetivo

1. A sincronização com a DoK continua atualizando os decks já cadastrados, mas **não insere mais decks novos sozinha**: mostra "X decks encontrados na DoK que ainda não estão no ForgeBase. Deseja trazê-los?", com a opção de trazer todos ou selecionar quais.
2. Salvar um deck que a DoK ainda não conhece: o app pede para a DoK importá-lo do Master Vault e tenta de novo, em vez de mostrar "dados incompletos".
3. Perfil sem decks mostra uma mensagem que leva à sincronização.
4. Tela de usuário (`/user`) e Decks globais (`/home`): mesmo layout de hoje, com fontes, ícones e botões no padrão visual das specs 03 e 06.
5. Ícone da casa **Ouboros** (`assets/houses/ouboros.png`), que entrou com a expansão Draconian Measures.

## Diagnóstico

### Deck que não entrava (`1452019a-1daa-4a35-a832-80ab81190e95`)

- É de **Draconian Measures** (`expansion` 928 no Master Vault; casas Ekwidon, Ouboros e Unfathomable). A DoK suporta a expansão (`Expansion.kt`).
- A DoK só conhece decks que alguém importou. Para um deck desconhecido, `GET v3/decks/{id}` devolve **HTTP 200 com `{"deck":{},"sasVersion":N}`**: o mesmo corpo de um ID inexistente.
- `deckParse` não encontra `housesAndCards` e lança `FormatException`; `mastervault.dart` mostra `MASTER_VAULT.INCOMPLETE_DECK_DATA`.
- No código da DoK (`DeckEndpoints.kt`), `POST https://decksofkeyforge.com/api/decks/{id}/import` importa o deck do Master Vault. É o que o botão "Import Deck" do site usa, e **não exige login nem API Key** (`WebSecurity.kt`: só `/*/secured/*` é autenticado). Resultados observados em 2026-12-06:
  - deck existente: HTTP 200, corpo `true`, em ~1 s; logo depois o `v3` devolveu o deck completo (SAS 81, AERC 74, percentil 96,9);
  - ID inexistente no Master Vault: HTTP 417, `{"message":"No deck found with Master Vault Deck Id: …"}`.
- **Risco:** esse endpoint é da API interna do site, não da `public-api`. Pode mudar sem aviso; o app precisa sobreviver à falha dele.

### Marcar o deck como "owned" na DoK pela API

**Não é possível com a API Key.** A `public-api` só tem leituras (o único `POST` é a geração de chave, que exige login). Marcar como owned é `POST /api/userdeck/secured/{id}/owned`, que exige a sessão (JWT) do site da DoK, obtida com e-mail e senha do usuário na DoK. Guardar a senha da DoK no app está fora de questão (ver débito 1 do contexto).

Consequência: um deck cadastrado no ForgeBase pelo QR/ID e que não esteja marcado como owned na DoK **não aparece no `my-decks`**. Isso não afeta a posse no ForgeBase (que é dada pelo `user_email`), só a sincronização. Para facilitar, a página do deck ganha o link "Abrir na DoK" (`https://decksofkeyforge.com/decks/{id}`), onde o usuário marca como owned em um toque.

### Sincronização atual

`syncDoK` lê `v1/my-decks` e, para cada deck: insere se não existe (`added`), reivindica se abandonado (`claimed`), atualiza se `_needsUpdate` (`updated`). O usuário não escolhe nada.

## Mudanças

### 1. Importação automática na DoK (`lib/utils/dok_api.dart`)

- `getStatistics(deckId, apiKey, {bool importIfMissing = false})`:
  - Se a resposta for 200 e `body.deck` for um `Map` vazio (ou sem `housesAndCards`), retorna `{"status": 404}` em vez de lançar `FormatException`. **Com `importIfMissing: false`, todo o resto continua igual** (cadastro, troca de chave e `updateApiKey` usam o deck fixo e só olham o status).
  - Com `importIfMissing: true` e deck vazio: chama `importDeck(deckId)`; se der `true`, refaz o `GET v3` até 2 vezes, com 2 s de intervalo, e retorna o primeiro resultado com deck completo. Se ainda vier vazio: `{"status": 404}`.
- Novo `Future<int> importDeck(String deckId)`: `POST https://decksofkeyforge.com/api/decks/$deckId/import`, sem header de API Key, timeout de 30 s. Retorna `200` se o corpo for `true`; `404` se HTTP 417 ou corpo `false`; o status HTTP nos demais casos; `0` em exceção.
- Opcional, callback `onStage(DeckFetchStage stage)` com `fetching | importing | saving` para a UI mostrar as etapas (protótipo, tela "Deck ainda não importado na DoK"). `saving` é chamado pelo `saveDeck`.
- Conta de requisições: o import não usa a API Key, então não entra no limite de 25/min; os `GET v3` extras entram (no máximo 3 por deck).

### 2. Onde a importação automática é usada

| Chamada | `importIfMissing` |
|---|---|
| `saveDeck` (QR/ID via Master Vault) | `true` |
| `rebuildDeck` (botão Reconstruir) | `true` |
| `importSelectedDecks` (item 3) | não usa `v3`: os dados vêm do `my-decks` |
| Validação da API Key (`_auth_services.dart`, `updateApiKey`) | `false` |

Mensagens:
- `saveDeck` com status 404 → nova chave `MASTER_VAULT.DECK_NOT_ON_DOK`: "A DoK ainda não tem este deck. Confira o ID ou tente de novo em alguns minutos."
- `INCOMPLETE_DECK_DATA` continua para `FormatException` (resposta com deck, mas malformada).

### 3. Sincronização em duas etapas (`lib/utils/_firebase_collections.dart`)

`syncDoK` deixa de gravar decks novos e de reivindicar abandonados:

- Não existe no Firestore → vai para `result.pending` (não grava).
- `user_email == ''` → vai para `result.pending` com `abandoned: true` (não grava).
- Outro dono → `ownedByOthers` (igual).
- Do usuário → `_needsUpdate` → `updated` / `unchanged` (igual).

`DeckSyncResult`:
- Remove `added` e `claimed`.
- Ganha `final List<Map> pending = []` (os mapas já parseados do `my-decks`, com `abandoned` em um campo à parte, sem ir para o Firestore) e o getter `total` inclui `pending.length`.

Novo método:

```dart
Future<DeckImportResult> importSelectedDecks(
  String userEmail,
  List<Map> decks, {
  void Function(int done, int total)? onProgress,
});
```

- Para cada deck, relê `decks/{vaulId}` (o estado pode ter mudado entre as etapas) e aplica as regras de posse: não existe → `insertDeck` → `added`; abandonado → `insertDeck` → `claimed`; virou de outro dono → `ownedByOthers`; já é do usuário → `unchanged`.
- Blocos de 10 em paralelo, `try/catch` por deck (`failed`), como no `syncDoK`.
- `DeckImportResult`: `added`, `claimed`, `failed`, `ownedByOthers`.
- Sem mudanças em `firestore.rules`: as gravações são as mesmas de hoje.

### 4. Fluxo de UI da sincronização

A lógica sai de `edituser.dart` para um componente reutilizável, `lib/components/dok_sync.dart`, com `Future<void> runDoKSync(BuildContext context, {required ValueChanged<String?> onProgress})`. Ele é usado pelo botão de sync do perfil, pelo estado vazio do perfil e pelo botão que já existe em `/edituser`.

1. Durante a busca e a atualização: mesmo progresso de hoje (`SYNC_FETCHING`, `SYNC_PROGRESS`) no botão que disparou.
2. Erro (401, 429, 0, outro): mesmo `SnackBar` de hoje.
3. Fim: diálogo "Sincronização concluída" (protótipo, tela 3):
   - linhas de `updated`, `unchanged`, `ownedByOthers` (com nomes) e `failed`, como hoje;
   - se `pending` não estiver vazio, um bloco destacado (borda `#FFB800`) com `SYNC_PENDING_QUESTION` ("{count} decks encontrados na DoK que ainda não estão no ForgeBase. Deseja trazê-los?"), até 3 nomes em chips + "+N", e `SYNC_PENDING_ABANDONED` quando algum for abandonado;
   - botões: **Trazer todos ({count})** (primário), **Selecionar decks**, **Agora não**. Sem `pending`, só **Fechar**;
   - se `total == 0`: `SYNC_NO_DECKS`, como hoje.
4. **Selecionar decks** abre a tela de seleção (protótipo, tela 4): rota `/sync-select`, sem navbar, recebe a lista `pending`. AppBar com voltar, título `SYNC_SELECT_TITLE` e ação "Marcar todos"/"Limpar". Cada item: casas (`HouseAvatar` 26 px), expansão, nome em Cinzel, selo do SAS (`sasTier`) e selo "Abandonado · será reivindicado". Começa com **todos marcados**. Rodapé com "{n} de {total} selecionados" e botão **Trazer selecionados ({n})**, desabilitado com 0. Ao confirmar, volta (`pop`) com a lista escolhida.
5. **Trazer todos** ou a confirmação da seleção chamam `importSelectedDecks` com progresso (`SYNC_IMPORTING`: "Trazendo decks {done}/{total}") e terminam com um `SnackBar` de resumo (`SYNC_IMPORTED`: "{count} deck(s) adicionados"; somar `ownedByOthers`/`failed` se houver). O stream de `/user` atualiza a lista sozinho.
6. Guarda contra toque duplo em todos os botões (`_isSyncing`/`_isImporting`); checar `mounted` depois de cada `await`.

### 5. Tela de usuário (`lib/pages/user.dart`)

O layout atual **não muda** (avatar centralizado, nome, "Editar perfil", contadores, "Meus decks", ordenação, lista de `CardWidget`). Só fontes, ícones e botões são ajustados, seguindo o protótipo (telas 1 e 2):

- **Avatar** de 100 px com anel em gradiente (`#F7C548` → `#B692F6` → `#5A3BA8`) e a sombra deslocada `#15121C`; sem foto, as iniciais em Cinzel sobre `DeckColors.surface` no lugar do `Icons.person`.
- **Nome** em Cinzel 21, `DeckColors.textTitle`.
- **Editar perfil**: botão em pílula (`#39364B`, altura 40) com ícone de lápis em `#B692F6`.
- **Contadores** Decks e **Correntes**, como hoje (Correntes continua `0`: a feature virá em outra spec). Número em Cinzel 22 (Decks em `#FFB800`), rótulo em 13 px `textMuted` com ícone pequeno, separados por uma linha vertical. Não há "Melhor SAS".
- **"Meus decks"** em Cinzel 18. Ações à direita: scanner (`ForgebaseActionIconButton`), **sincronizar com a DoK** (novo, ícone; mostra o spinner durante o sync) e busca.
- **Ordenação**: continuam os dois dropdowns, com rótulo "Ordenar por" e cada um em uma caixa `DeckColors.surface` com borda `#3E3A4E` e raio 10; a seta de direção em `#B692F6`.
- Chip da busca ativa como hoje.
- Lista continua com `CardWidget`, sem mudanças.
- **Estado vazio** (stream sem decks e sem busca ativa), no lugar dos cards: painel com borda tracejada, ilustração simples (pilha de cards com o ícone de sync), título `USER.EMPTY_TITLE`, texto `USER.EMPTY_TEXT`, botão primário **Sincronizar com a DoK** (dispara o item 4) e botão secundário **Ou escaneie o QR de um deck** (`/camera`). Com busca ativa e sem resultado, continua `HOME.NO_DECKS_FOUND`.
- `LOADING_DECKS` vira um `CircularProgressIndicator` centralizado.

### 5.1. Decks globais (`lib/pages/home.dart`)

Mesmo modelo do perfil (protótipo: "Decks globais · novo modelo"). Só visual: a janela deslizante, a busca e a ordenação continuam com a mesma lógica.

- Sai a `AppBar`. O fundo passa a ser o `CustomBackground` (como no perfil), com `SafeArea` no topo.
- **Cabeçalho** (padding 20/16/0): título `HOME.GLOBAL_DECKS` em Cinzel 22 bold `textTitle` e, abaixo, `HOME.GLOBAL_DECKS_SUBTITLE` em 13 px `textMuted`; à direita, botão redondo de busca (44 px, fundo `#39364B`, `Icons.search`, tooltip `HOME.SEARCH_DECKS`).
- **Ordenação:** a mesma linha responsiva do perfil (rótulo `HOME.SELECT_SORTING_METHOD` flexível em até 2 linhas, dropdown em caixa com largura máxima de 160 px e `isExpanded`, botão quadrado de 48 px que inverte a direção). Extrair essa linha para um componente compartilhado (`lib/components/sort_bar.dart`) usado pelas duas telas. Mudar a ordenação continua chamando `_resetAndLoad()`.
- **Busca ativa:** chip com ícone de lupa (`#B692F6`), o termo e o "x" que limpa (`HOME.CLEAR_SEARCH` como tooltip), fundo `#39364B`, raio total.
- Lista, indicadores de carregamento, "Fim dos decks!" e navbar continuam iguais.

| Chave nova | pt-BR |
|---|---|
| `HOME.GLOBAL_DECKS_SUBTITLE` | Todos os decks cadastrados no ForgeBase |

### 6. Página do deck (`lib/pages/deck.dart`)

- Ação "Abrir na DoK" (`url_launcher`, `https://decksofkeyforge.com/decks/{vaulId}`), visível para qualquer usuário, para quem quiser marcar o deck como owned lá. Texto `DECK.OPEN_ON_DOK`.
- **Posição (decidida: opção A do protótipo):** no fim da página, depois de "Todos os traits" (`_allTraits`), com 20 px de espaço acima. Botão de largura total, altura mínima 56, raio 16, fundo `#39364B`, borda de 1,5 px em `#B692F6`, ícone `Icons.open_in_new` em `#B692F6` e o texto `DECK.OPEN_ON_DOK` (16 px, peso 500). Abaixo, centralizado, `DECK.OPEN_ON_DOK_HINT` em 13 px `textMuted`. Se o `launchUrl` falhar, `SnackBar` com `DECK.OPEN_ON_DOK_ERROR`.

### 7. Ícone Ouboros

- Adicionar `assets/houses/ouboros.png` (100×100, já na branch). O nome segue `houseAsset`: "Ouboros" → `ouboros.png`. A pasta já está declarada no `pubspec.yaml`, então não há mais nada a fazer.

### 8. Traduções (`pt-BR`, `en`, `es`, manter BOM)

| Chave | pt-BR |
|---|---|
| `MASTER_VAULT.DECK_NOT_ON_DOK` | A DoK ainda não tem este deck. Confira o ID ou tente de novo em alguns minutos. |
| `MASTER_VAULT.IMPORTING_ON_DOK` | Importando o deck na DoK… |
| `EDIT_USER.SYNC_PENDING_QUESTION` | {count} decks encontrados na DoK que ainda não estão no ForgeBase. Deseja trazê-los? |
| `EDIT_USER.SYNC_PENDING_ABANDONED` | Inclui {count} deck(s) abandonado(s) que podem ser reivindicados. |
| `EDIT_USER.SYNC_BRING_ALL` | Trazer todos ({count}) |
| `EDIT_USER.SYNC_SELECT` | Selecionar decks |
| `EDIT_USER.SYNC_NOT_NOW` | Agora não |
| `EDIT_USER.SYNC_SELECT_TITLE` | Trazer da DoK |
| `EDIT_USER.SYNC_SELECT_HINT` | Decks marcados como seus na DoK que ainda não estão no ForgeBase. |
| `EDIT_USER.SYNC_SELECT_ALL` | Marcar todos |
| `EDIT_USER.SYNC_SELECT_NONE` | Limpar |
| `EDIT_USER.SYNC_SELECTED_COUNT` | {count} de {total} selecionados |
| `EDIT_USER.SYNC_BRING_SELECTED` | Trazer selecionados ({count}) |
| `EDIT_USER.SYNC_ABANDONED_TAG` | Abandonado · será reivindicado |
| `EDIT_USER.SYNC_IMPORTING` | Trazendo decks {done}/{total} |
| `EDIT_USER.SYNC_IMPORTED` | {count} deck(s) adicionado(s) |
| `USER.SYNC_DECKS` | Sincronizar com a DoK |
| `USER.EMPTY_TITLE` | Seu cofre ainda está vazio |
| `USER.EMPTY_TEXT` | Traga de uma vez os decks que você marcou como seus na Decks of KeyForge. É só sincronizar com a DoK. |
| `USER.EMPTY_SCAN` | Ou escaneie o QR de um deck |
| `DECK.OPEN_ON_DOK` | Abrir na Decks of KeyForge |
| `DECK.OPEN_ON_DOK_HINT` | Veja as cartas e marque o deck como seu na DoK para ele entrar na sincronização. |
| `DECK.OPEN_ON_DOK_ERROR` | Não foi possível abrir a Decks of KeyForge. |

`EDIT_USER.SYNC_ADDED`, `SYNC_CLAIMED` e `USER.LOADING_DECKS` ficaram sem uso e foram removidas. Remover as chaves que ficarem sem uso (conferir com grep em `lib/`).

### 9. Contexto (`specs/00-project-context.md`)

- Seção 4: rota `/sync-select`; componente `dok_sync.dart`; `/user` com estado vazio e ações.
- Seção 6: `v3` devolve `{"deck":{}}` para deck desconhecido; endpoint `POST /api/decks/{id}/import` (não público, sem API Key, 417 para ID inexistente); a `public-api` não permite marcar decks como owned.
- Seção 7, fluxos 3 e 4: importação automática; sync em duas etapas.
- Seção 9: novo débito, "dependência de endpoint interno da DoK para importar decks".

## Fora do escopo

- Marcar decks como owned na DoK pelo app (exige login na DoK, ver diagnóstico).
- Alianças (`v1/my-alliances`): o app não tem modelo para decks de aliança.

## Como testar

1. **Deck desconhecido pela DoK:** escolher um deck do Master Vault que a DoK ainda não tenha (`v3` devolve `{"deck":{}}`) e salvar pelo QR/ID → as etapas aparecem e o deck é salvo com SAS. Com um ID inventado → `DECK_NOT_ON_DOK`, sem travar.
2. **Reconstruir** um deck: continua funcionando.
3. **Sync com decks novos:** apagar (no console) um deck próprio do Firestore e sincronizar → resumo com "1 deck encontrado…"; **Trazer todos** → o deck volta à lista.
4. **Selecionar:** com 2 ou mais pendentes, desmarcar um e confirmar → só os marcados entram. Botão desabilitado com 0.
5. **Abandonado:** `user_email: ''` em um deck que está no `my-decks` → aparece em pendentes com o selo; ao trazer, vira do usuário.
6. **Agora não** → nada é gravado; sincronizar de novo mostra os mesmos pendentes.
7. **Perfil vazio:** conta sem decks → estado vazio; o botão sincroniza; o botão de QR abre `/camera`.
8. **Perfil com decks:** mesmo layout de antes, contadores Decks e Correntes, ordenação e busca funcionando, botão de sync com spinner.
9. Casa Ouboros aparece com o ícone no card do deck Draconian Measures.
10. Cadastro e troca de API Key continuam validando a chave.
11. `flutter analyze` e `flutter test` sem erros.
