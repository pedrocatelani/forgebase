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
| Challonge API | Só um link na página About. Não haverá integração: torneios têm implementação própria (spec 10). | https://challonge.com/pt_BR/connect.html |

---

## 2. Glossário do domínio (KeyForge)

| Termo | Significado | Onde aparece no código |
|---|---|---|
| **Deck** | No KeyForge, cada deck é único, gerado por algoritmo, com 36 cartas divididas em 3 casas. Não é possível montar ou alterar um deck. | Coleção `decks` |
| **Casa (House)** | Facção. Todo deck tem exatamente 3. | `housesNames` (lista de 3), `houses` (com as cartas), `assets/houses/<nome>.png` |
| **Expansão (Expansion)** | Coleção/set do deck, no formato `CALL_OF_THE_ARCHONS` | `expansion` |
| **Æmber** | Recurso do jogo usado para forjar chaves | `expectedAember`, `aemberControl`, `bonusAember` |
| **Chains** | Penalidade de compra de cartas no jogo | Não usado no app. O contador do perfil deu lugar à badge em exposição (spec 09) |
| **Master Vault** | Site oficial onde o deck é registrado e consultado | `lib/pages/mastervault.dart` (WebView) |
| **ID do deck / Vault ID** | UUID de 36 caracteres que identifica o deck no Master Vault e na DoK | Campo `vaulId` e ID do documento Firestore |
| **QR code do deck** | Fica na carta de identidade do deck. O scanner usa os últimos 17 caracteres e remove os hífens. | `lib/pages/idscanner.dart` |
| **SAS** | Synergy And Antisynergy Rating: nota geral do deck calculada pela DoK | `sas`, `sasPercentile`, `synergy`, `antiSynergy` |
| **AERC** | Nota base da DoK: soma dos traits do deck, sem contar sinergia | `aerc` (vem de `aercScore`) |
| **Traits DoK** | Métricas que compõem o AERC | `expectedAember`, `aemberControl`, `creatureControl`, `efficiency`, `recursion`, `effectivePower`, `creatureProtection`, `disruption`, `other` |
| **DoK API Key** | Chave pessoal que cada usuário gera no site da DoK. É obrigatória no cadastro. | `users.api_key` |
| **GAS** | Genetic Algorithm Score: o projeto irmão de pesquisa | Página About |
| **Badge** | Conquista do perfil em 4 estágios (acorrentado, não forjado, Æmber, Æmber negro). Ativas: Decks, Top 5 SAS e Torneios (pontos do top 3, spec 10); as demais aparecem como "Em breve" | `lib/utils/badges.dart`, `assets/icons/badges/` |

---

## 3. Stack

- **Flutter / Dart** (SDK `^3.7.0`), temas escuros próprios por casa (spec 12): `ForgeTheme` (`ThemeExtension`) em `lib/theme/forge_theme.dart`, aplicado por `ThemeController` (`ValueNotifier` em volta do `MaterialApp`, troca na hora). O último tema fica em cache no aparelho (`shared_preferences`, chave `house_theme`).
- **Firebase**: projeto `forgebase-88b12`, com Auth (e-mail/senha e Google, via `google_sign_in`) e Cloud Firestore. As plataformas **Android** e **iOS** estão configuradas (`firebase.json`, `firebase_options.dart`).
- **Plataformas-alvo**: **Android** e **iOS**. O iOS é compilado só pelo CI (IPA não assinado, spec 11), para sideload dos testadores. Há plano de uma versão **Windows**: evite APIs ou plugins exclusivos de mobile quando houver alternativa multiplataforma, e isole o que for exclusivo (scanner, câmera, WebView).
- **HTTP**: pacote `http` para chamar a DoK.
- **i18n**: `easy_localization`, com `pt-BR` (padrão e fallback), `en` e `es`.
- **UI**: `carousel_slider`, `iconly`, `flutter_svg` (ícones de estatística em SVG), `google_fonts` (Cinzel nos títulos).
- **Dispositivo**: `mobile_scanner` 7.x (QR; a dependência `camera` foi removida, nada a importava), `image_picker` (foto de perfil), `webview_flutter` (Master Vault), `url_launcher`.
- Android: `applicationId = com.example.forgebase`, `minSdk = 23`. Kotlin 2.1.0, AGP 8.9.1 e Gradle 8.11.1 (exigidos pelo `mobile_scanner` 7.x). O ML Kit usa a variante *unbundled* (`dev.steenbakker.mobile_scanner.useUnbundled=true` em `android/gradle.properties`), porque a variante embutida traz `libbarhopper_v3.so` com alinhamento de 4 KB; o modelo é baixado pelo Google Play Services. Todas as `.so` do APK de release arm64 precisam ter LOAD alinhado a 16 KB (Android 15+).
- iOS: bundle id `com.example.forgebase`, deployment target 13.0, `ios/Podfile` versionado. Não há Mac local: o build só roda no CI (GitHub Actions, Flutter 3.29.0).

---

## 4. Estrutura do código

```
lib/
  main.dart                  Inicializa EasyLocalization e Firebase
  firebase_options.dart      Gerado pelo FlutterFire
  theme/
    forge_theme.dart         HouseTheme (8 temas, preço, assets), ForgeTheme (tokens de cor), buildTheme e context.fb
    theme_controller.dart    Tema ativo (ValueNotifier), cache local, apply e reset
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
    badges.dart              Badges, marcos, estágios e escolha da badge em exposição
    search_text.dart         Normalização de texto e prefixos da busca de contas
    navigation.dart          openPlayer (o próprio uid abre /user) e openBadges
    swiss.dart               Lógica pura do suíço (classificação, emparelhamento, pontos); sem Firebase
    star_aember.dart         Lógica pura da Star Æmber (marcos, ganhos, gastos, saldo derivado)
    star_aember_service.dart Resumo, compra e troca de tema no perfil (Firestore)
    changelog.dart           Lista fixa de novidades (número, data, chave `NEWS.Enn`) e controle da última vista
    tournaments.dart         Modelos e TournamentService (Firestore) dos torneios, inclusive `SealedDeck` e o vínculo do deck do selado
assets/
  translations/{pt-BR,en,es}.json
  houses/<casa>.png          Ícones das casas (nome em minúsculas, só letras e números: "Star Alliance" vira staralliance.png)
  icons/stats/{medal,flat}/  Ícones SVG das estatísticas do deck (medalhão e versão chapada)
  icons/badges/<badge>_<estágio>.svg  Ícones das badges (6 badges × 4 estágios)
  icons/themes/<casa>.svg    Silhuetas das casas e star_aember.svg (brancas; tingidas com ColorFilter)
  instructions/instructionN.jpg  Imagens dos carrosséis (1–10 Master Vault, 11–18 cadastro)
specs/                       Specs de features e este documento
tool/gen_stat_icons.py       Gera os SVGs de assets/icons/stats
tool/gen_badge_icons.py      Gera os SVGs de assets/icons/badges
tool/gen_theme_icons.py      Gera os SVGs de assets/icons/themes (não edite os SVGs à mão)
```

Não existe camada de modelo: decks e usuários circulam como `Map<dynamic, dynamic>`. Não há gerência de estado: só `StatefulWidget` + `setState`.

### Rotas (`lib/pages/forgebase.dart`)

| Rota | Tela | Observação |
|---|---|---|
| `/login` | `LoginPage` | Rota inicial quando não há usuário logado |
| `/complete-profile` | `CompleteProfilePage` | Completar cadastro de quem entrou com Google sem `users/{email}` (nome, API Key, idioma, "Sair"). Rota inicial se há usuário logado sem documento (decidido em `main.dart`) |
| `/register` | `RegisterPage` | Carrossel explica como obter a API Key da DoK |
| `/user` | `UserPage` | Rota inicial quando há usuário logado. Perfil com a badge em exposição + "Meus decks" + botões de scanner, sincronizar com a DoK e busca. Sem decks, mostra o estado vazio (sincronizar ou escanear QR) |
| `/home` | `HomePage` | Decks globais, sem `AppBar` (cabeçalho com título, subtítulo e busca sobre `CustomBackground`), janela deslizante de 60 decks (3 páginas de 20), `CardWidget.extent` fixo. A lupa abre `/search` |
| `/settings` | `SettingsPage` | Idioma, "Temas" (tema ativo e saldo de Star Æmber), "Novidades" (selo "Novo" enquanto a última entrada não foi vista), "Enviar feedback", "Feedbacks recebidos" (só admin, com selo de novos) e link para About |
| `/about` | `AboutPage` | Localizada (pt-BR, en, es) |
| `/edituser` | `EditUserPage` | Foto, sincronização com a DoK, troca de senha, logout, exclusão de conta, nome/API Key |
| `/camera` | `QRScannerScreen` | Scanner de QR + entrada manual de ID. Argumento opcional `SealedScanArgs(code, name, place, openManual)`: em modo torneio (deck do selado) esconde a navbar, mostra cabeçalho com voltar e o nome do torneio, o diálogo "Deck encontrado!" avisa o ícone que o deck vai ganhar e `openManual` abre o diálogo de ID já no primeiro frame |
| `/mastervault` | `MasterVault` | Recebe o ID (String) ou `SealedVaultArgs(id, sealed)` e abre keyforgegame.com. Em modo torneio, ao salvar: recusa deck já vinculado a outro selado, importa com `saveDeck` só se o deck não existe ou está abandonado, chama `linkSealedDeck` e volta para `/tournament` (`popUntil`) |
| `/deck` | `DeckPage` | Recebe `{"id": vaulId}` e lê o deck do Firestore. Se existir `sealed_decks/{id}`, mostra o ícone da badge Torneios (por colocação) ao lado do nome e a seção "Torneio selado". No fim, botão "Abrir na DoK" |
| `/sync-select` | `SyncSelectPage` | Seleção dos decks da DoK a trazer na sincronização (spec 08). Recebe a lista `pending` como argumento e devolve a lista escolhida via `pop`. Sem navbar |
| `/player` | `PlayerPage` | Perfil público de outro jogador (spec 09). Recebe `{"uid"}`. Usa o tema do dono do perfil (`Theme(data: buildTheme(...))`) e mostra o selo "Tema <Casa>" quando não é o Padrão. Sem navbar |
| `/search` | `SearchPage` | Busca com seletor Contas/Decks (spec 09). Sem navbar |
| `/badges` | `BadgesPage` | Badges e progresso. Recebe `{"uid","name","deckCount","sasTop5","tournamentPoints","featured"}`; no próprio perfil, permite escolher a badge em exposição. Sem navbar |
| `/tournaments` | `TournamentsPage` | Lista de torneios (spec 10), aba da navbar |
| `/tournament` | `TournamentPage` | Recebe `{"code"}`. Uma tela por estado (open, running, finished), em tempo real. Em torneio selado encerrado, mostra o card de pendência/deck registrado do jogador e a seção "Decks do selado". Sem navbar |
| `/tournament/create` | `TournamentCreatePage` | Cria o torneio ou, com `{"code"}`, edita (só com inscrições abertas). Sem navbar |
| `/tournament/join` | `TournamentJoinPage` | Entrar com código de 5 caracteres, taxa, selado e seletor de deck. Sem navbar |
| `/tournament/add-player` | `TournamentAddPlayerPage` | Recebe `{"code"}`. Organizador adiciona jogador com conta (busca) ou sem conta (nome). Sem navbar |
| `/themes` | `ThemesPage` | Loja e escolha do tema (spec 12): saldo de Star Æmber, grade dos 8 temas e folha com prévia, descrição e ação (usar, comprar, faltam N). Sem navbar |
| `/star-aember` | `StarAemberPage` | Saldo, ganhas/gastas/disponíveis, progresso até o próximo marco de decks, conquistas e tabela "Como ganhar" (spec 12). Sem navbar |
| `/news` | `NewsPage` | Novidades: linha do tempo das specs 12 a 01, lista fixa em `lib/utils/changelog.dart`. Ao abrir, marca a mais recente como vista (`shared_preferences`, chave `news_last_seen`). Sem navbar |
| `/feedback` | `FeedbackPage` | Envio de feedback (spec 06). Sem navbar |
| `/admin/feedbacks` | `AdminFeedbacksPage` | Lista paginada com filtros Todos/Novos/Lidos. Só admin: quem não é volta para `/settings`. Sem navbar |
| `/admin/feedback` | `AdminFeedbackDetailPage` | Recebe `{"id": docId}`. Só admin. Sem navbar |

A navbar (`ForgebaseCrystalNavigationBar`) tem 4 abas, nesta ordem: `home`, `tournaments`, `user`, `settings`, definidas pelo enum público `NavTab` (`crystal_nav_bar.dart`, com `route`). As telas com navbar usam `NavTab.values[index]` e navegam para `tab.route`. **O nome do valor do enum precisa ser igual ao nome da rota.**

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
| `ForgebaseCrystalNavigationBar` | Navbar flutuante própria (spec 06): pílula no item ativo, `BackdropFilter`, ícones `home_outlined`, `emoji_events_outlined`, `person_outline` e `settings_outlined`. Mesma API (`currentIndex`, `onTap`) |
| `CategoryBadge` (`admin_feedbacks.dart`) | Selo colorido da categoria do feedback |
| `ForgebaseActionIconButton` | Botão de ícone roxo (`#8A109F`) |
| `runDoKSync` (`dok_sync.dart`) | Fluxo único de sincronização com a DoK (progresso, erros, resumo, seleção e importação). Usado por `/user` e `/edituser` |
| `ProfileHeader` / `ProfileAvatar` (`profile_header.dart`) | Cabeçalho de `/user` e `/player` (avatar, nome, decks e badge em exposição). O avatar também aparece na busca e no dono do deck |
| `FeaturedBadge` / `BadgeIcon` | Badge em exposição e ícone SVG de uma badge em um estágio |
| `DeckPickerSheet` (`showDeckPicker`) | Folha com busca por nome sobre os decks do usuário, ordenados por SAS; devolve `DeckPick` (deck ou "sem deck") |
| `ReportSheet` (`showReportSheet`) | Folha de resultado da mesa: vencedor, chaves 0–3, validação e aviso de "foi ao tempo" |
| `MatchCard` / `MatchStatusPill` | Mesa do torneio com status (texto e cor), jogadores, decks e ações |
| `StandingsTable` | Tabela V–D, SoS, SoSE, ±CH com legenda dos desempates |
| `FeeCard` | Taxa de inscrição com a chave Pix e botão de copiar |
| `sealed_deck_widgets.dart` | `SealedPendingCard`, `SealedLinkedCard`, `SealedDecksSection`, `SealedListBanner` e as cores por tier do ícone do selado (spec 10, adendo) |
| `tournament_widgets.dart` | `TColors`, `TCard`, `TPill`, `TButton`, `TStepper`, `SasMedallion` e helpers (`runGuarded`, `formatMoney`) dos torneios |
| `ForgeCard` (`forge_card.dart`) | Card com contorno `ink` e sombra sólida, nas cores do tema (spec 12) |
| `SubPage` (`sub_page.dart`) | Esqueleto das telas sem navbar com `AppBar` transparente e `CustomBackground` |
| `StarAemberIcon` / `StarAemberChip` (`star_aember_icon.dart`) | Ícone da moeda tingido pelo tema e chip com o saldo |
| `ThemePreview` (`theme_preview.dart`) | Prévia de um tema (gradiente, silhueta, ícone da casa e 3 bolinhas) |
| `DashedBorderPainter` | Borda tracejada dos estados vazios |
| `ButtonNoOutline` | Botão transparente de largura total |
| `PasswordField` | Campo de senha com botão para mostrar/ocultar |
| `SearchHelper` (`search_dialog.dart`) | Diálogo de busca (em `/user` e `/player`) por nome com debounce de 500 ms |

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

### `profiles/{uid}`

Parte pública do usuário (spec 09). **Nunca inclua e-mail ou API Key aqui.**

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | `displayName` (até 100 caracteres) |
| `name_search` | lista de string | Prefixos normalizados para a busca (até 20 caracteres cada, 200 itens) |
| `thumb` | string | Foto 128×128 em PNG/base64 (até 90.000 caracteres) ou `''` |
| `featured_badge` | string | Badge escolhida para exposição ou `''`. Guarda a escolha, nunca o estágio |
| `deck_count`, `sas_top5` | número | Só para a lista da busca; o perfil recalcula pelos decks |
| `tournament_points` | número (opcional) | Soma de `awards[uid]` dos torneios com `awarded_uids array-contains uid` (spec 10). Gravado por `syncProfile`; opcional nas regras para não quebrar versões antigas |
| `theme` | string (opcional) | Tema ativo: `padrao` (padrão), `geistoid`, `redemption`, `sanctum`, `skyborn`, `untamed`, `saurian` ou `shadows` (spec 12). Precisa ser `padrao` ou estar em `owned_themes` |
| `owned_themes` | lista de string (opcional) | Temas comprados (até 7, sem `padrao`). Gravado por `StarAemberService.buyTheme` com `arrayUnion` |
| `updated_at` | timestamp | `serverTimestamp()` |

O saldo de Star Æmber não é gravado: é derivado no cliente (marcos ganhos menos o preço dos temas em `owned_themes`, mínimo 0). Como os temas são cosméticos, a fraude no cliente é aceita (spec 12).

Criado e atualizado por `syncProfile` (cadastro, abertura de `/user`, troca de nome ou foto e fim da sincronização com a DoK). Contas antigas só aparecem na busca depois de abrir a versão com a spec 09.

### `tournaments/{code}`, `players/{pid}` e `matches/{mid}`

Torneios suíços em melhor de 1 (spec 10). O ID do torneio é o código de entrada (5 caracteres de `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`). Campos principais: `name`, `date`, `owner_uid`, `owner_name`, `status` (`open` → `running` → `finished`), `rounds`, `current_round`, `sealed`, `fee`, `pix_key`, `player_uids` (só contas), `awards`, `awarded_uids`, `created_at`, `updated_at`.

- `players/{pid}`: `pid` é o `uid` (com conta) ou `g_<aleatório>` (sem conta); `name`, `uid`, `deck_id`, `deck_name`, `deck_expansion`, `deck_sas`, `dropped`, `joined_at`.
- `matches/{mid}`: `mid = r{rodada}t{mesa}`; `round`, `table`, `a`, `b` (`b == ''` é bye), `a_uid`, `b_uid`, `status` (`pending`, `reported`, `confirmed`, `disputed`), `winner`, `keys_a`, `keys_b`, `reported_by`.
- Pontos do top 3 (só com 4+ contas e 3+ rodadas): 4–7 contas 6/4/2, 8–15 12/8/4, 16+ 18/12/6. Jogador sem conta não recebe e não desloca os pontos.
- Consultas sem `orderBy` no servidor (sem índice composto): `player_uids array-contains`, `owner_uid ==` e `awarded_uids array-contains`.

### `sealed_decks/{vaulId}`

Vínculo de um deck a um torneio selado (adendo da spec 10). Um deck só participa de **um** selado. Fica fora de `decks/{vaulId}` porque `insertDeck` regrava aquele documento inteiro.

| Campo | Tipo | Descrição |
|---|---|---|
| `code` | string | Código do torneio |
| `name` | string | Nome do torneio no momento do vínculo |
| `uid` | string | Jogador que vinculou (`pid` em `players`) |
| `place` | número | Colocação final (1 = campeão), de `computeStandings` |
| `wins`, `losses` | número | Campanha |
| `players` | número | Total de inscritos |
| `date` | timestamp | Data do torneio (ou criação, se não houver data) |
| `linked_at` | timestamp | `request.time` |

Gravado por `TournamentService.linkSealedDeck` num único `WriteBatch` (cria o novo, atualiza `players/{uid}` e apaga o antigo numa troca). Ícone por colocação: 1º Æmber negro, 2º e 3º Æmber, demais Não forjado (`sealedTierForPlace`). A pendência de registrar o deck é o `deck_id` vazio do jogador com conta em torneio `finished` e `sealed`.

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
| `owner_uid` | (app) | `uid` do dono, que liga o deck ao perfil público. `''` em deck abandonado. Ausente em decks antigos até o dono abrir `/user` (`syncOwnerName`) |
| `user_email` | (app) | Dono do deck. `''` = deck **abandonado** (o dono excluiu a conta), que qualquer usuário pode reivindicar |

Campos ausentes na resposta viram `0`. A falta de `housesAndCards` lança `FormatException`.

**Regras de posse:** um deck tem no máximo 1 dono. Se o usuário tentar cadastrar um deck de outro dono, a operação é recusada. Se o deck estiver abandonado, ele é reatribuído a quem cadastrou. Ao excluir a conta, os decks do usuário viram abandonados e não são apagados.

---

### Regras de segurança (`firestore.rules`)

| Caminho | Regra atual |
|---|---|
| `users/{userEmail}` | Leitura pelo dono (`request.auth.token.email == userEmail`) ou por admin (`is_admin`, para mostrar a foto do autor de um feedback; o documento inteiro, inclusive `api_key`, fica legível para admins). Exclusão só pelo dono. Criação e atualização só pelo dono, com os campos restritos a `user`, `api_key`, `user_image`, `language` e `is_admin`; `user` precisa ser o e-mail do dono e não pode mudar, e `is_admin` não pode ser criado nem alterado pelo app |
| `decks/{deckId}` | Leitura para qualquer usuário autenticado (ranking global). Criação só com `user_email` igual ao e-mail do usuário e `vaulId` igual ao ID do documento. Atualização com `vaulId` inalterado e: o dono mantém ou abandona o deck (`user_email` vira `''`), ou qualquer usuário reivindica um deck abandonado (`user_email == ''`) para si. Exclusão negada. `owner_uid`, se enviado, só pode ser o `uid` de quem grava, `''` ou o valor anterior |
| `profiles/{uid}` | Leitura para qualquer usuário autenticado. Criação, atualização e exclusão só pelo dono, com campos exatos e limites de tamanho (`tournament_points`, `theme` e `owned_themes` são opcionais; `theme` precisa ser `padrao` ou um tema de `owned_themes`) |
| `tournaments/{code}` | Leitura para autenticados. Criação só pelo organizador (`status: open`, `current_round: 0`, código válido). Atualização pelo organizador com transições `open→running→finished`, campos de configuração só com o torneio aberto e `awards` só na transição para `finished` (até 3 entradas, valores 2/4/6/8/12/18); por outro usuário, só entrar ou sair (`player_uids` com o próprio `uid`, torneio aberto). Exclusão pelo organizador com o torneio não encerrado |
| `tournaments/{code}/players/{pid}` | Leitura para autenticados. Criação com o torneio aberto pelo organizador (conta: `pid == uid`; sem conta: `g_...`) ou pelo próprio jogador; torneio selado exige deck vazio. Atualização pelo organizador (não encerrado) ou pelo jogador (só deck, com torneio aberto e não selado; `dropped` de `false` para `true` com torneio em andamento; ou só os campos de deck com torneio `finished` e `sealed`, desde que `getAfter(sealed_decks/{deck_id})` tenha o mesmo `code` e `uid`). Exclusão com o torneio aberto |
| `sealed_decks/{deckId}` | Leitura para autenticados. Criação só pelo próprio `uid`, com campos exatos e tipos válidos, `linked_at == request.time`, torneio `finished` e `sealed` e `getAfter(players/{uid}).deck_id == deckId` (a unicidade vem do ID do documento). Sem `update`. Exclusão só pelo próprio `uid` e só se `getAfter(players/{uid}).deck_id != deckId` (troca de deck). Colocação e campanha vêm do cliente: as regras não recalculam |
| `tournaments/{code}/matches/{mid}` | Leitura para autenticados. Criação e exclusão pelo organizador. Atualização com o torneio `running`: organizador grava o resultado da rodada atual; participante reporta (`reported`, resultado válido) ou confirma/contesta o reporte do oponente |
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
3. **Adicionar deck por QR/ID** (no deck do selado de um torneio, ver adendo da spec 10: `/camera` e `/mastervault` recebem os argumentos do torneio e, no fim, vinculam o deck em vez de ir para `/user`): `/camera` lê o QR (últimos 17 caracteres sem hífen) ou recebe o ID digitado → `/mastervault` com o ID → o usuário copia o ID, busca o deck na WebView do Master Vault e toca em salvar → o app pega os **últimos 36 caracteres da URL atual** como UUID → `saveDeck` → DoK `v3/decks` (se a DoK não conhece o deck, ele é importado pelo `POST /api/decks/{id}/import` e o `GET` é refeito; ID inexistente mostra `DECK_NOT_ON_DOK`) → Firestore → `/user`.
4. **Sincronizar com a DoK** (botão em `/user`, estado vazio de `/user` e botão em `/edituser`, via `runDoKSync`): em duas etapas. 1) `syncDoK` chama `importDoKDecks` (qualquer falha vira `status` 0 ou o HTTP da DoK) e, para cada deck (blocos de 10 em paralelo), lê `decks/{vaulId}`: atualiza se for do usuário e `_needsUpdate` (campos de SAS/estatísticas mudaram, falta `owner_name` ou alguma carta não tem `rarity`), ignora se tiver outro dono, e **não grava** decks inexistentes ou abandonados: vão para `pending` (com `abandoned: true` quando for o caso). Devolve um `DeckSyncResult` (updated, unchanged, failed, ownedByOthers, pending). 2) O diálogo de resumo pergunta se o usuário quer trazer os pendentes (**Trazer todos**, **Selecionar decks** em `/sync-select` ou **Agora não**); `importSelectedDecks` relê cada deck, reaplica as regras de posse e grava (`DeckImportResult`: added, claimed, failed, ownedByOthers). Erros por status (401, 429, 0, outro) viram SnackBar.
5. **Decks globais** (`/home`): `orderBy` em `sas | name | aerc | synergy`, crescente ou decrescente. Janela deslizante de no máximo 60 decks: `startAfterDocument(lastDoc).limit(20)` para baixo e `endBeforeDocument(firstDoc).limitToLast(20)` para cima, a ~600 px da borda, com `jumpTo` compensando os 20 itens removidos/inseridos (card de altura fixa). A busca fica em `/search`.
6. **Meus decks** (`/user`): stream em `decks where user_email == email`, com ordenação e busca feitas no cliente.
7. **Idioma** (`/settings`): grava em `users.language` e aplica com `setLocale`. Se der erro, volta ao idioma anterior.
8. **Feedback** (`/feedback`): categoria + mensagem (10 a 1000 caracteres) gravadas em `feedbacks`, com limite de 60 s entre envios no cliente. Admins (`is_admin`) veem "Feedbacks recebidos" em `/settings`, listam por filtro (paginação de 20) e abrem o detalhe para marcar como lido/novo, copiar o e-mail e responder por `mailto:`.
9. **Busca e perfil público**: em `/search`, Contas consulta `profiles` por `name_search arrayContains` (limite de 20) e Decks carrega a coleção inteira uma vez por abertura da tela, filtrando no cliente. O perfil também abre pelo nome do dono em `/deck`. As badges são calculadas a partir dos decks.
10. **Temas e Star Æmber** (spec 12): ao entrar (e-mail ou Google) e ao abrir `/user`, `applyProfileTheme` lê `theme` do perfil e aplica; logout e exclusão da conta voltam ao Padrão. Em `/themes`, comprar grava `owned_themes` + `theme` e aplica na hora. `/player` mostra a tela no tema do dono (`Theme(data: buildTheme(...))`).

---

## 8. Convenções e guardrails

### Gerais
- Siga o `CLAUDE.md`: specs em `/specs`, poucos comentários, sem commits/PRs automáticos.
- **README da feature = descrição do PR**, que segue o modelo `.github/pull_request_template.md`: link do card no Trello, natureza, mudanças, como testar, dependências e como o Claude testou. Quando pedido, preencha esse modelo de forma objetiva.
- Cada spec deve referenciar o card do Trello correspondente quando houver ([board](https://trello.com/b/ANMuRtHD/forgebase)).
- Commits no padrão Conventional Commits com escopo: `feat(lib/)`, `fix(userPage)`, `refactor(components)`.

### Textos e i18n
- **Toda string visível passa por `translate('SECAO.CHAVE')`**, e a chave precisa existir nos **três** arquivos (`pt-BR`, `en`, `es`). Os arquivos `pt-BR` e `es` têm BOM UTF-8 e o `en` não tem: mantenha como está.
- Seções de chave atuais: `COMMON, AUTH, REGISTER, HOME, USER, EDIT_USER, SCANNER, DECK, MASTER_VAULT, FIREBASE, LANGUAGES, ABOUT, SETTINGS, THEMES, NEWS, FEEDBACK, NAV, BADGES, SEARCH, PLAYER, TOURNAMENT`. Prefira reaproveitar uma seção antes de criar outra.
- Interpolação: `namedArgs` com `{nome}` no JSON.
- Idioma novo: adicionar em `main.dart` (`supportedLocales`), em `language.dart` (as duas tabelas), nos itens de idioma das telas Settings/EditUser e criar o JSON.

### Dados
- Nunca renomeie campos do Firestore (`vaulId`, `user_email`, `api_key`...) sem uma spec de migração: há dados em produção.
- Campos novos de deck entram em `DoKApi.deckParse` com fallback (`?? 0`) e passam a existir só em decks salvos ou sincronizados depois da mudança. Leituras precisam tolerar o campo ausente.
- Antes de gravar um deck, respeite as regras de posse e abandono da seção 5.
- Ícone de casa: use `houseAsset(nome)` / `HouseAvatar`: `assets/houses/<nome em minúsculas, só letras e números>.png`. Casa nova da DoK precisa do PNG, senão aparece o fallback com a inicial.

### UI e navegação
- Telas com navbar: `extendBody: true` + `ForgebaseCrystalNavigationBar` + `NavTab` (`crystal_nav_bar.dart`).
- Use os componentes existentes antes de criar novos.
- **Cores: use `context.fb` (tokens do `ForgeTheme`), nunca `Color(0x...)` para cor neutra.** Só ficam fixas as cores com significado (faixas do SAS, Top x%, sinergia/antissinergia em `DeckColors`, `TColors.gold/green/red`, ícones de estatística, badges, raridade, Selado, pódio e status). Tela nova precisa funcionar nos 8 temas.
- O splash nativo (`flutter_native_splash`, `#2A1A4A`) não segue o tema.
- Feedback ao usuário via `SnackBar`. Depois de `await`, cheque `mounted` antes de usar o `context`.
- Ao ligar o loading de ações assíncronas, faça guarda contra toque duplo (ver `_isSavingDeck` em `mastervault.dart`).

### Testes e validação
- Há testes de badges, busca, tradução (paridade de chaves) e do suíço (`test/swiss_test.dart`); `test/widget_test.dart` carrega a tradução pt-BR. Rode `flutter analyze` e `flutter test` antes de entregar.

---

## 9. Débitos técnicos e riscos conhecidos

Registrados para que nenhuma implementação piore estes pontos sem perceber. Corrigi-los exige spec própria.

| # | Ponto | Onde |
|---|---|---|
| 1 | API Key da DoK salva em texto puro no Firestore | `users.api_key` |
| 2 | Resolvido em `fix/FirestoreRules`: ver specs/01-firestore-security-rules.md | `firestore.rules` |
| 3 | Foto de perfil em base64 dentro do documento (limite de 1 MiB do Firestore) | `uploadUserImage` |
| 4 | Busca global carrega a coleção `decks` inteira, sem `limit` (uma vez por abertura de `/search`) | `search.dart` |
| 5 | O ID do deck no Master Vault é extraído dos últimos 36 caracteres da URL (frágil se a URL mudar) | `mastervault.dart` |
| 6 | O QR code é interpretado como "últimos 17 caracteres sem hífen" | `idscanner.dart` |
| 7 | A validação da API Key depende de um deck fixo continuar existindo na DoK | `_auth_services.dart`, `_firebase_collections.dart` |
| 8 | Resolvido na spec 03: o percentil usa `formatStat` e `topPercent` | `deck.dart` |
| 9 | Resolvido na spec 06: "Settings" e "About Us" agora são traduzidos (seção `SETTINGS`) | `settings.dart` |
| 10 | Resolvido nas specs 07 (login com Google) e 09 (Chains deu lugar à badge em exposição) | `login.dart`, `user.dart` |
| 11 | Mistura de `pushNamed` e `pushReplacementNamed` entre as abas (a pilha de telas cresce) | telas com navbar |
| 12 | `applicationId` ainda é `com.example.forgebase`; `pubspec.yaml` mantém a descrição padrão | Android / pubspec |
| 13 | Nomes com erro de digitação mantidos por compatibilidade: `FirebaseColletion`, `vaulId` | utils |
| 14 | Sem camada de modelo tipado, decks circulam como `Map` | geral |
| 15 | Decks antigos não têm os campos novos das cartas nem `owner_name` (o nome é preenchido por `syncOwnerName`). A sincronização com a DoK também regrava esses decks (via `_needsUpdate`). O botão **Reconstruir** (só o dono) regrava o deck inteiro a partir da DoK e é a forma de atualizá-los | `deck.dart`, `rebuildDeck` |
| 16 | Dependência de endpoint interno da DoK para importar decks: `POST /api/decks/{id}/import` não faz parte da `public-api`, não tem contrato e pode mudar sem aviso. Se falhar, o cadastro de deck novo mostra `DECK_NOT_ON_DOK` | `dok_api.dart` (`importDeck`) |
| 17 | `test/widget_test.dart` falha por falta do mock de `shared_preferences` (já falhava antes da spec 09) | `test/widget_test.dart` |

---

## 10. Decisões e questões em aberto

### Decididas (2026-12-04)
- Plataforma atual: Android (e iOS para builds de teste). Windows planejado.
- Login com Google e integração com a GAS estão no roadmap: não remover os pontos de entrada. (Challonge e Chains: ver as decisões de 2026-12-14.)
- Regras do Firestore versionadas em `firestore.rules`. Ainda não há índices compostos.
- DoK: sem limite global de requisições; alguns endpoints limitam por API Key.
- O modelo de README de feature é o `.github/pull_request_template.md`.
- Regra de `decks` endurecida (débito 2): criação só com `user_email` do próprio usuário, atualização só pelo dono ou para reivindicar deck abandonado, exclusão negada. Ver [01-firestore-security-rules.md](01-firestore-security-rules.md).

### Decididas (2026-12-14, spec 09)
- Torneios terão implementação própria no ForgeBase. A API do Challonge não será usada (não lista torneios em que o jogador só participou e o plano grátis tem 500 requisições por mês). O link na página About continua.
- O contador Chains do perfil foi aposentado e deu lugar à badge em exposição. O termo do jogo continua no glossário.
- Perfis são públicos para qualquer usuário logado, sem opção de perfil privado.

### Em aberto
Nenhuma no momento.
