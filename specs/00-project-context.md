# ForgeBase: contexto do projeto

Dicionário e guardrail para implementações futuras. Antes de escrever uma spec ou implementar algo, consulte este documento. Se a mudança contrariar algo daqui, atualize o documento junto com o código.

> Levantamento feito em 2026-12-04 a partir do código (`master` em `106bf0d`), do repositório no GitHub, do repositório GAS e da documentação pública disponível da DoK.

---

## 1. O que é

O ForgeBase é um app Flutter que facilita a vida de jogadores de **KeyForge**. Com ele, o jogador:

- cadastra os próprios decks: escaneando o QR code da carta de identidade do deck, digitando o ID ou sincronizando com a conta na Decks of KeyForge;
- consulta as estatísticas de cada deck (SAS, AERC, sinergia etc.), que vêm da API da **Decks of KeyForge (DoK)**;
- navega por um ranking global com todos os decks cadastrados no app.

Começou em 14/04/2025 como projeto de faculdade (Fatec São José do Rio Preto) de 4 amigos: Pedro Catelani, Tales Brandt, Gustavo Souza e Gustavo Minghetti. Projetos e serviços relacionados:

| Projeto | O que é | Link |
|---|---|---|
| ForgeBase | Este app | https://github.com/pedrocatelani/forgebase |
| GAS (Genetic Algorithm Score) | API/estudo em Python que pontua decks com algoritmo genético e simulação de batalhas, a partir de dados da DoK. Integração com o app planejada. | https://github.com/pedrocatelani/aerc-sas-kf |
| Decks of KeyForge (DoK) | Site/API de terceiros que é a fonte de todas as estatísticas dos decks | https://decksofkeyforge.com |
| Master Vault | Site oficial do KeyForge onde os decks são registrados | https://www.keyforgegame.com |
| Trello | Board de tarefas do time (privado) | https://trello.com/b/ANMuRtHD/forgebase |
| Challonge API | Integração planejada (torneios). Hoje só aparece na página About. | https://challonge.com/pt_BR/connect.html |

---

## 2. Glossário do domínio (KeyForge)

| Termo | Significado | Onde aparece no código |
|---|---|---|
| **Deck** | No KeyForge, cada deck é único, gerado por algoritmo, com 36 cartas divididas em 3 casas. Não é possível montar ou alterar um deck. | Coleção `decks` |
| **Casa (House)** | Facção. Todo deck tem exatamente 3. | `housesNames` (lista de 3), `houses` (com as cartas), `assets/houses/<nome>.png` |
| **Expansão (Expansion)** | Coleção/set do deck, no formato `CALL_OF_THE_ARCHONS` | `expansion` |
| **Æmber** | Recurso do jogo usado para forjar chaves | `expectedAember`, `aemberControl`, `bonusAember` |
| **Chains** | Penalidade de compra de cartas no jogo | Rótulo `USER.CHAINS` na tela de usuário, com valor fixo `0` (feature planejada) |
| **Master Vault** | Site oficial onde o deck é registrado e consultado | `lib/pages/mastervault.dart` (WebView) |
| **ID do deck / Vault ID** | UUID de 36 caracteres que identifica o deck no Master Vault e na DoK | Campo `vaulId` e ID do documento Firestore |
| **QR code do deck** | Fica na carta de identidade do deck. O scanner usa os últimos 17 caracteres e remove os hífens. | `lib/pages/idscanner.dart` |
| **SAS** | Synergy And Antisynergy Rating: nota geral do deck calculada pela DoK | `sas`, `sasPercentile`, `synergy`, `antiSynergy` |
| **AERC** | Nota base da DoK: soma dos traits do deck, sem contar sinergia | `aerc` (vem de `aercScore`) |
| **Traits DoK** | Métricas que compõem o AERC | `expectedAember`, `aemberControl`, `creatureControl`, `efficiency`, `recursion`, `effectivePower`, `creatureProtection`, `disruption`, `other` |
| **DoK API Key** | Chave pessoal que cada usuário gera no site da DoK. É obrigatória no cadastro. | `users.api_key` |
| **GAS** | Genetic Algorithm Score: o projeto irmão de pesquisa | Página About |

---

## 3. Stack

- **Flutter / Dart** (SDK `^3.7.0`), tema escuro próprio (`geistoidTheme` em `lib/pages/forgebase.dart`).
- **Firebase**: projeto `forgebase-88b12`, com Auth (e-mail/senha e Google, via `google_sign_in`) e Cloud Firestore. Só a plataforma **Android** está configurada (`firebase.json`, `firebase_options.dart`).
- **Plataformas-alvo**: hoje só **Android**. Há plano de uma versão **Windows**: evite APIs ou plugins exclusivos de mobile quando houver alternativa multiplataforma, e isole o que for exclusivo (scanner, câmera, WebView).
- **HTTP**: pacote `http` para chamar a DoK.
- **i18n**: `easy_localization`, com `pt-BR` (padrão e fallback), `en` e `es`.
- **UI**: `carousel_slider`, `iconly`, `flutter_svg` (ícones de estatística em SVG), `google_fonts` (Cinzel nos títulos).
- **Dispositivo**: `mobile_scanner` 7.x (QR; a dependência `camera` foi removida, nada a importava), `image_picker` (foto de perfil), `webview_flutter` (Master Vault), `url_launcher`.
- Android: `applicationId = com.example.forgebase`, `minSdk = 23`. Kotlin 2.1.0, AGP 8.9.1 e Gradle 8.11.1 (exigidos pelo `mobile_scanner` 7.x). O ML Kit usa a variante *unbundled* (`dev.steenbakker.mobile_scanner.useUnbundled=true` em `android/gradle.properties`), porque a variante embutida traz `libbarhopper_v3.so` com alinhamento de 4 KB; o modelo é baixado pelo Google Play Services. Todas as `.so` do APK de release arm64 precisam ter LOAD alinhado a 16 KB (Android 15+).

---

## 4. Estrutura do código

```
lib/
  main.dart                  Inicializa EasyLocalization e Firebase
  firebase_options.dart      Gerado pelo FlutterFire
  pages/                     Uma tela por arquivo; forgebase.dart define o MaterialApp e as rotas
  components/                Widgets reutilizáveis
  utils/
    dok_api.dart             Cliente da API DoK (inclui importação de deck) + parser de deck
    _firebase_collections.dart  Acesso ao Firestore (classe FirebaseColletion)
    _auth_services.dart      Login, cadastro, logout, exclusão e edição de usuário
    _get_info.dart           Leitura de um deck no Firestore
    language.dart            Normalização de códigos de idioma <-> Locale
    translate.dart           Wrapper translate(key): deixa a chave em maiúsculas e chama .tr()
    feedback_category.dart   Enum FeedbackCategory (valor, tradução, ícone e cor) e formatação de data do feedback
    deck_format.dart         Formatação de deck: asset de casa, expansão, números por idioma, faixa do SAS
assets/
  translations/{pt-BR,en,es}.json
  houses/<casa>.png          Ícones das casas (nome em minúsculas, só letras e números: "Star Alliance" vira staralliance.png)
  icons/stats/{medal,flat}/  Ícones SVG das estatísticas do deck (medalhão e versão chapada)
  instructions/instructionN.jpg  Imagens dos carrosséis (1–10 Master Vault, 11–18 cadastro)
specs/                       Specs de features e este documento
tool/gen_stat_icons.py       Gera os SVGs de assets/icons/stats
```

Não existe camada de modelo: decks e usuários circulam como `Map<dynamic, dynamic>`. Não há gerência de estado: só `StatefulWidget` + `setState`.

### Rotas (`lib/pages/forgebase.dart`)

| Rota | Tela | Observação |
|---|---|---|
| `/login` | `LoginPage` | Rota inicial quando não há usuário logado |
| `/complete-profile` | `CompleteProfilePage` | Completar cadastro de quem entrou com Google sem `users/{email}` (nome, API Key, idioma, "Sair"). Rota inicial se há usuário logado sem documento (decidido em `main.dart`) |
| `/register` | `RegisterPage` | Carrossel explica como obter a API Key da DoK |
| `/user` | `UserPage` | Rota inicial quando há usuário logado. Perfil + "Meus decks" + botões de scanner, sincronizar com a DoK e busca. Sem decks, mostra o estado vazio (sincronizar ou escanear QR) |
| `/home` | `HomePage` | Decks globais, sem `AppBar` (cabeçalho com título, subtítulo e busca sobre `CustomBackground`), janela deslizante de 60 decks (3 páginas de 20), `CardWidget.extent` fixo |
| `/settings` | `SettingsPage` | Idioma, "Enviar feedback", "Feedbacks recebidos" (só admin, com selo de novos) e link para About |
| `/about` | `AboutPage` | Localizada (pt-BR, en, es) |
| `/edituser` | `EditUserPage` | Foto, sincronização com a DoK, troca de senha, logout, exclusão de conta, nome/API Key |
| `/camera` | `QRScannerScreen` | Scanner de QR + entrada manual de ID |
| `/mastervault` | `MasterVault` | Recebe o ID (String) como argumento e abre keyforgegame.com |
| `/deck` | `DeckPage` | Recebe `{"id": vaulId}` e lê o deck do Firestore. No fim, botão "Abrir na DoK" |
| `/sync-select` | `SyncSelectPage` | Seleção dos decks da DoK a trazer na sincronização (spec 08). Recebe a lista `pending` como argumento e devolve a lista escolhida via `pop`. Sem navbar |
| `/feedback` | `FeedbackPage` | Envio de feedback (spec 06). Sem navbar |
| `/admin/feedbacks` | `AdminFeedbacksPage` | Lista paginada com filtros Todos/Novos/Lidos. Só admin: quem não é volta para `/settings`. Sem navbar |
| `/admin/feedback` | `AdminFeedbackDetailPage` | Recebe `{"id": docId}`. Só admin. Sem navbar |

A navbar (`ForgebaseCrystalNavigationBar`) tem 3 abas, nesta ordem: `home`, `user`, `settings`. Cada tela declara o próprio `enum _SelectedTab { home, user, settings }` e navega para `'/${tab.name}'`. **O nome do valor do enum precisa ser igual ao nome da rota.**

### Componentes

| Componente | Uso |
|---|---|
| `CustomBackground` | Gradiente roxo → `#1C1B22` atrás das telas |
| `SortBar` | Linha de ordenação (rótulo, dropdown `sas/name/aerc/synergy` e botão de direção), usada em `/home` e `/user` |
| `CardWidget` | Card-resumo de deck (casas, expansão, selo do SAS, "Top x%" e 6 traits), com altura fixa (`CardWidget.extent`, 272 px com margens). Ao tocar, abre `/deck` |
| `CardBonus` e `BonusIcon` (`stat_icon.dart`) | Bônus de carta (Æmber, captura, dano, compra, descarte) e seu ícone SVG chapado (16 px) |
| `showCardImage` (`card_image_dialog.dart`) | Diálogo com a imagem da carta (zoom 1x a 4x), aberto ao tocar no nome da carta na página do deck |
| `StatIcon` (`stat_icon.dart`) | Ícone SVG de uma estatística (`StatTrait`); medalhão a partir de 24 px, chapado abaixo. Também define `StatCategory` (cor e rótulo) |
| `HouseAvatar` | Ícone redondo de casa, com fallback de inicial quando falta o PNG |
| `ForgebaseCrystalNavigationBar` | Navbar flutuante própria (spec 06): pílula no item ativo, `BackdropFilter`, ícones `home_outlined`, `person_outline` e `settings_outlined`. Mesma API (`currentIndex`, `onTap`) |
| `CategoryBadge` (`admin_feedbacks.dart`) | Selo colorido da categoria do feedback |
| `ForgebaseActionIconButton` | Botão de ícone roxo (`#8A109F`) |
| `runDoKSync` (`dok_sync.dart`) | Fluxo único de sincronização com a DoK (progresso, erros, resumo, seleção e importação). Usado por `/user` e `/edituser` |
| `ButtonNoOutline` | Botão transparente de largura total |
| `PasswordField` | Campo de senha com botão para mostrar/ocultar |
| `SearchHelper` (`search_dialog.dart`) | Diálogo de busca por nome com debounce de 500 ms |

---

## 5. Modelo de dados (Firestore)

### `users/{email}`

| Campo | Tipo | Descrição |
|---|---|---|
| `user` | string | E-mail (igual ao ID do documento) |
| `api_key` | string | API Key da DoK, **em texto puro** |
| `user_image` | string | Foto de perfil em base64 (< 1 MiB). Fica `''` quando não há foto |
| `language` | string | `pt-BR` \| `en` \| `es` (sempre normalizado) |
| `is_admin` | bool (opcional) | `true` para a equipe. Gravado **só pelo console do Firebase**; o app e as regras nunca deixam o usuário criar ou alterar. Sem o campo, não é admin |

O nome de exibição fica no `displayName` do Firebase Auth, e não no documento.

### `feedbacks/{id automático}`

| Campo | Tipo | Descrição |
|---|---|---|
| `user_email` | string | E-mail do autor (igual ao do token) |
| `user_name` | string | `displayName` no envio (até 100 caracteres; `''` se não houver) |
| `category` | string | `SUGGESTION` \| `IMPROVEMENT` \| `CRITICISM` \| `BUG` \| `OTHER` |
| `message` | string | De 10 a 1000 caracteres |
| `language` | string | Idioma do app no envio |
| `status` | string | `new` \| `read` |
| `created_at` | timestamp | `serverTimestamp()` |

Os feedbacks permanecem quando o usuário exclui a conta. Ver [06-feedback-para-a-equipe.md](06-feedback-para-a-equipe.md).

### `decks/{vaulId}`

Gerado por `DoKApi.deckParse` mais o campo `user_email`:

| Campo | Origem na DoK | Observação |
|---|---|---|
| `vaulId` | `keyforgeId` | **Grafia `vaulId` (sem "t") é intencional/legada.** Use-a em queries |
| `name`, `expansion` | `name`, `expansion` | |
| `sas`, `aerc`, `synergy`, `antiSynergy`, `sasPercentile` | `sasRating`, `aercScore`, `synergyRating`, `antisynergyRating`, `sasPercentile` | |
| `creatureCount`, `actionCount`, `artifactCount`, `upgradeCount` | mesmo nome | |
| `expectedAember`, `aemberControl`, `creatureControl`, `efficiency`, `recursion`, `effectivePower`, `creatureProtection`, `disruption`, `other` | `expectedAmber`, `amberControl`, mesmos nomes nos demais | Atenção: na DoK é *Amber*, no app é *Aember* |
| `bonusAember` | `rawAmber` | |
| `totalPower`, `totalArmor`, `keyCheatCount` | mesmo nome | |
| `archivesTargetted` | `cardArchiveCount` | |
| `archivesRandom` | `cardDrawCount` | Nome do campo não bate com a origem |
| `houses` | `housesAndCards` | `[{name, cards: [{title, url, rarity, maverick, anomaly, legacy, enhanced, bonusAember, bonusCapture, bonusDamage, bonusDraw, bonusDiscard}]}]`. Os campos além de `title` e `url` só existem em decks salvos depois da spec 04 ou reconstruídos; a leitura tolera a ausência |
| `housesNames` | `housesAndCards[].house` | Lista de 3 nomes de casa |
| `lastSasUpdate` | `lastSasUpdate` | Usado para saber se o deck precisa ser atualizado |
| `owner_name` | (app) | `displayName` do dono no momento da gravação. `''` em deck abandonado. É atualizado por `syncOwnerName` (ao abrir "Meus decks" e ao trocar o nome) |
| `user_email` | (app) | Dono do deck. `''` = deck **abandonado** (o dono excluiu a conta), que qualquer usuário pode reivindicar |

Campos ausentes na resposta viram `0`. A falta de `housesAndCards` lança `FormatException`.

**Regras de posse:** um deck tem no máximo 1 dono. Se o usuário tentar cadastrar um deck de outro dono, a operação é recusada. Se o deck estiver abandonado, ele é reatribuído a quem cadastrou. Ao excluir a conta, os decks do usuário viram abandonados e não são apagados.

---

### Regras de segurança (`firestore.rules`)

| Caminho | Regra atual |
|---|---|
| `users/{userEmail}` | Leitura pelo dono (`request.auth.token.email == userEmail`) ou por admin (`is_admin`, para mostrar a foto do autor de um feedback; o documento inteiro, inclusive `api_key`, fica legível para admins). Exclusão só pelo dono. Criação e atualização só pelo dono, com os campos restritos a `user`, `api_key`, `user_image`, `language` e `is_admin`; `user` precisa ser o e-mail do dono e não pode mudar, e `is_admin` não pode ser criado nem alterado pelo app |
| `decks/{deckId}` | Leitura para qualquer usuário autenticado (ranking global). Criação só com `user_email` igual ao e-mail do usuário e `vaulId` igual ao ID do documento. Atualização com `vaulId` inalterado e: o dono mantém ou abandona o deck (`user_email` vira `''`), ou qualquer usuário reivindica um deck abandonado (`user_email == ''`) para si. Exclusão negada |
| `feedbacks/{id}` | Criação por qualquer usuário autenticado, com campos exatos, `user_email` igual ao do token, categoria, idioma e `status: 'new'` válidos, mensagem de 10 a 1000 caracteres e `created_at == request.time`. Leitura só para admin (`isAdmin()`, via `get` em `users/{email}.is_admin`). Atualização só de `status` (`new` \| `read`), só admin. Exclusão negada |
| Qualquer outro caminho | Negado |

- O ID do documento do usuário precisa ser **exatamente** o e-mail do token (o Firebase Auth guarda o e-mail em minúsculas). Por isso o app normaliza o e-mail com `trim().toLowerCase()` no cadastro e no login.
- Índices compostos ficam em `firestore.indexes.json` (referenciado em `firebase.json`). Hoje há um: `feedbacks` por `status` ascendente + `created_at` descendente (filtros Novos/Lidos). As demais queries usam índices automáticos; query nova que combine `where` com `orderBy` em outro campo exige novo índice.
- Toda nova coleção precisa de um `match` explícito: o fallback nega tudo.
- Alterações de regras e índices são publicadas com `firebase deploy --only firestore:rules,firestore:indexes`, depois de revisadas.

## 6. Integração com a DoK

- Base: `https://decksofkeyforge.com/public-api/`
- Autenticação: header `Api-Key: <chave do usuário>`
- Endpoints usados:
  - `GET v3/decks/{deckId}`: um deck. O retorno fica em `body.deck`.
  - `POST https://decksofkeyforge.com/api/decks/{id}/import`: pede à DoK que importe um deck do Master Vault. **Não é da `public-api`**: é o endpoint do botão "Import Deck" do site, sem API Key nem login. HTTP 200 com corpo `true` em ~1 s; HTTP 417 se o ID não existe no Master Vault. Pode mudar sem aviso.
  - `GET v1/my-decks?page=N`: decks da conta do usuário. Devolve só os decks **owned**, 100 por página; o app pagina a partir de 0 até receber uma página com menos de 100 decks (timeout de 30 s por requisição). Cada item vem em `item.deck`.
- Deck desconhecido da DoK: `GET v3/decks/{id}` devolve HTTP 200 com `{"deck":{}}` (igual a um ID inexistente). `getStatistics` trata como status 404; com `importIfMissing: true` (`saveDeck`, `rebuildDeck`) chama o import e refaz o `GET` até 2 vezes, com 2 s de intervalo.
- A `public-api` só tem leituras: **não dá para marcar decks como owned** (exige login no site). Deck cadastrado pelo app que não esteja owned na DoK não aparece no `my-decks`; a página do deck tem o link "Abrir na DoK" para isso.
- **Validação da API Key**: o app faz um `GET v3/decks/c340a4e0-eec2-4b80-b333-178b65b6f596` (deck fixo) e considera a chave válida se receber HTTP 200. Isso acontece no cadastro e na troca de chave.
- O corpo da resposta é decodificado como UTF-8 (`response.bodyBytes`). Em modo debug, o corpo inteiro vai para o log.
- **Limites**: **25 requisições por minuto por API Key** (o contador zera a cada minuto); acima disso, HTTP 429. Chave inexistente: HTTP 401. Trate ambos de forma amigável e evite laços de requisição desnecessários.

---

## 7. Fluxos principais

1. **Cadastro**: nome, e-mail, senha, confirmação, API Key DoK e idioma. A API Key é validada → cria o usuário no Auth → `users/{email}` → `/home`.
2. **Login**: Auth → lê `language` → `setLocale` → `/home`. "Esqueci a senha" usa `sendPasswordResetEmail`. **Login com Google** (`google_sign_in` 7.x, `signInWithGoogle`): se `users/{email}` existe, aplica o idioma e vai a `/home`; senão vai a `/complete-profile` (`completeProfile` valida a API Key como no cadastro e cria o documento). Contas só Google reautenticam com Google ao excluir a conta e não têm troca de senha. Exige SHA-1/SHA-256 no Firebase e `google-services.json` com `oauth_client`.
3. **Adicionar deck por QR/ID**: `/camera` lê o QR (últimos 17 caracteres sem hífen) ou recebe o ID digitado → `/mastervault` com o ID → o usuário copia o ID, busca o deck na WebView do Master Vault e toca em salvar → o app pega os **últimos 36 caracteres da URL atual** como UUID → `saveDeck` → DoK `v3/decks` (se a DoK não conhece o deck, ele é importado pelo `POST /api/decks/{id}/import` e o `GET` é refeito; ID inexistente mostra `DECK_NOT_ON_DOK`) → Firestore → `/user`.
4. **Sincronizar com a DoK** (botão em `/user`, estado vazio de `/user` e botão em `/edituser`, via `runDoKSync`): em duas etapas. 1) `syncDoK` chama `importDoKDecks` (qualquer falha vira `status` 0 ou o HTTP da DoK) e, para cada deck (blocos de 10 em paralelo), lê `decks/{vaulId}`: atualiza se for do usuário e `_needsUpdate` (campos de SAS/estatísticas mudaram, falta `owner_name` ou alguma carta não tem `rarity`), ignora se tiver outro dono, e **não grava** decks inexistentes ou abandonados: vão para `pending` (com `abandoned: true` quando for o caso). Devolve um `DeckSyncResult` (updated, unchanged, failed, ownedByOthers, pending). 2) O diálogo de resumo pergunta se o usuário quer trazer os pendentes (**Trazer todos**, **Selecionar decks** em `/sync-select` ou **Agora não**); `importSelectedDecks` relê cada deck, reaplica as regras de posse e grava (`DeckImportResult`: added, claimed, failed, ownedByOthers). Erros por status (401, 429, 0, outro) viram SnackBar.
5. **Decks globais** (`/home`): `orderBy` em `sas | name | aerc | synergy`, crescente ou decrescente. Janela deslizante de no máximo 60 decks: `startAfterDocument(lastDoc).limit(20)` para baixo e `endBeforeDocument(firstDoc).limitToLast(20)` para cima, a ~600 px da borda, com `jumpTo` compensando os 20 itens removidos/inseridos (card de altura fixa). **Com busca ativa, carrega a coleção inteira** e filtra pelo nome no cliente.
6. **Meus decks** (`/user`): stream em `decks where user_email == email`, com ordenação e busca feitas no cliente.
7. **Idioma** (`/settings`): grava em `users.language` e aplica com `setLocale`. Se der erro, volta ao idioma anterior.
8. **Feedback** (`/feedback`): categoria + mensagem (10 a 1000 caracteres) gravadas em `feedbacks`, com limite de 60 s entre envios no cliente. Admins (`is_admin`) veem "Feedbacks recebidos" em `/settings`, listam por filtro (paginação de 20) e abrem o detalhe para marcar como lido/novo, copiar o e-mail e responder por `mailto:`.

---

## 8. Convenções e guardrails

### Gerais
- Siga o `CLAUDE.md`: specs em `/specs`, poucos comentários, sem commits/PRs automáticos.
- **README da feature = descrição do PR**, que segue o modelo `.github/pull_request_template.md`: link do card no Trello, natureza, mudanças, como testar, dependências e como o Claude testou. Quando pedido, preencha esse modelo de forma objetiva.
- Cada spec deve referenciar o card do Trello correspondente quando houver ([board](https://trello.com/b/ANMuRtHD/forgebase)).
- Commits no padrão Conventional Commits com escopo: `feat(lib/)`, `fix(userPage)`, `refactor(components)`.

### Textos e i18n
- **Toda string visível passa por `translate('SECAO.CHAVE')`**, e a chave precisa existir nos **três** arquivos (`pt-BR`, `en`, `es`). Os arquivos JSON têm BOM UTF-8: mantenha.
- Seções de chave atuais: `COMMON, AUTH, REGISTER, HOME, USER, EDIT_USER, SCANNER, DECK, MASTER_VAULT, FIREBASE, LANGUAGES, ABOUT, SETTINGS, FEEDBACK, NAV`. Prefira reaproveitar uma seção antes de criar outra.
- Interpolação: `namedArgs` com `{nome}` no JSON.
- Idioma novo: adicionar em `main.dart` (`supportedLocales`), em `language.dart` (as duas tabelas), nos itens de idioma das telas Settings/EditUser e criar o JSON.

### Dados
- Nunca renomeie campos do Firestore (`vaulId`, `user_email`, `api_key`...) sem uma spec de migração: há dados em produção.
- Campos novos de deck entram em `DoKApi.deckParse` com fallback (`?? 0`) e passam a existir só em decks salvos ou sincronizados depois da mudança. Leituras precisam tolerar o campo ausente.
- Antes de gravar um deck, respeite as regras de posse e abandono da seção 5.
- Ícone de casa: use `houseAsset(nome)` / `HouseAvatar`: `assets/houses/<nome em minúsculas, só letras e números>.png`. Casa nova da DoK precisa do PNG, senão aparece o fallback com a inicial.

### UI e navegação
- Telas com navbar: `extendBody: true` + `ForgebaseCrystalNavigationBar` + `enum _SelectedTab { home, user, settings }`.
- Use os componentes existentes antes de criar novos. A paleta está no tema (`#1C1B22` fundo, `#B692F6` primária, `#FFB800` secundária) e nos roxos `#8A50EE` (navbar) e `#8A109F` (ações).
- Feedback ao usuário via `SnackBar`. Depois de `await`, cheque `mounted` antes de usar o `context`.
- Ao ligar o loading de ações assíncronas, faça guarda contra toque duplo (ver `_isSavingDeck` em `mastervault.dart`).

### Testes e validação
- Existe apenas `test/widget_test.dart` (carrega a tradução pt-BR). Rode `flutter analyze` e `flutter test` antes de entregar.

---

## 9. Débitos técnicos e riscos conhecidos

Registrados para que nenhuma implementação piore estes pontos sem perceber. Corrigi-los exige spec própria.

| # | Ponto | Onde |
|---|---|---|
| 1 | API Key da DoK salva em texto puro no Firestore | `users.api_key` |
| 2 | Resolvido em `fix/FirestoreRules`: ver specs/01-firestore-security-rules.md | `firestore.rules` |
| 3 | Foto de perfil em base64 dentro do documento (limite de 1 MiB do Firestore) | `uploadUserImage` |
| 4 | Busca global carrega a coleção `decks` inteira, sem `limit` (a janela deslizante não se aplica à busca) | `home.dart` |
| 5 | O ID do deck no Master Vault é extraído dos últimos 36 caracteres da URL (frágil se a URL mudar) | `mastervault.dart` |
| 6 | O QR code é interpretado como "últimos 17 caracteres sem hífen" | `idscanner.dart` |
| 7 | A validação da API Key depende de um deck fixo continuar existindo na DoK | `_auth_services.dart`, `_firebase_collections.dart` |
| 8 | Resolvido na spec 03: o percentil usa `formatStat` e `topPercent` | `deck.dart` |
| 9 | Resolvido na spec 06: "Settings" e "About Us" agora são traduzidos (seção `SETTINGS`) | `settings.dart` |
| 10 | Chains com valor fixo `0` (planejado, não remover). Login com Google implementado na spec 07 | `login.dart`, `user.dart` |
| 11 | Mistura de `pushNamed` e `pushReplacementNamed` entre as abas (a pilha de telas cresce) | telas com navbar |
| 12 | `applicationId` ainda é `com.example.forgebase`; `pubspec.yaml` mantém a descrição padrão | Android / pubspec |
| 13 | Nomes com erro de digitação mantidos por compatibilidade: `FirebaseColletion`, `vaulId` | utils |
| 14 | Sem camada de modelo tipado, decks circulam como `Map` | geral |
| 15 | Decks antigos não têm os campos novos das cartas nem `owner_name` (o nome é preenchido por `syncOwnerName`). A sincronização com a DoK também regrava esses decks (via `_needsUpdate`). O botão **Reconstruir** (só o dono) regrava o deck inteiro a partir da DoK e é a forma de atualizá-los | `deck.dart`, `rebuildDeck` |
| 16 | Dependência de endpoint interno da DoK para importar decks: `POST /api/decks/{id}/import` não faz parte da `public-api`, não tem contrato e pode mudar sem aviso. Se falhar, o cadastro de deck novo mostra `DECK_NOT_ON_DOK` | `dok_api.dart` (`importDeck`) |

---

## 10. Decisões e questões em aberto

### Decididas (2026-12-04)
- Plataforma atual: Android. Windows planejado.
- Challonge, Chains, login com Google e integração com a GAS estão no roadmap: não remover os pontos de entrada.
- Regras do Firestore versionadas em `firestore.rules`. Ainda não há índices compostos.
- DoK: sem limite global de requisições; alguns endpoints limitam por API Key.
- O modelo de README de feature é o `.github/pull_request_template.md`.
- Regra de `decks` endurecida (débito 2): criação só com `user_email` do próprio usuário, atualização só pelo dono ou para reivindicar deck abandonado, exclusão negada. Ver [01-firestore-security-rules.md](01-firestore-security-rules.md).

### Em aberto
Nenhuma no momento.
