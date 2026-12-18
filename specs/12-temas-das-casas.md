# 12 · Temas das casas, loja de Star Æmber e novidades

Status: **implementado** (fases 1, 2 e 3 e fechamento concluídos; regras do Firestore publicadas em 2026-12-18; testado em aparelho Android)
Branch: `feat/house-themes`
Protótipo: [ForgeBase — Temas das casas](https://claude.ai/artifact/BMJoXBqmJTVZeqTTp6PNmq)
Cards do Trello: [#7 Temas baseados em casas](https://trello.com/c/tFkwKu6A/7-temas-baseados-em-casas) e [#24 Ícone de detalhe](https://trello.com/c/lNqs2zLK/24-icone-de-detalhe)
Depende de: spec 09 (perfis públicos) e spec 10 (torneios, para os marcos)

## Objetivo

1. Temas visuais baseados nas casas do KeyForge: **Geistoid, Redemption, Sanctum, Skyborn, Untamed, Saurian e Shadows**. O tema **Padrão** (o visual atual, baseado em Geistoid) continua sendo o de todos.
2. Cada tema troca o fundo em fade e a paleta, e acrescenta a **silhueta da casa** de uma cor só, com pouca opacidade, junto com o fade (card #24).
3. Ao abrir o perfil de outro jogador, a tela usa o tema **dele**.
4. Os temas são comprados numa **loja** com **Star Æmber**, moeda ganha por marcos de uso.
5. Nova tela **Novidades** (changelog) nas Configurações, com uma entrada curta por spec.

## Decisões (com o dev, 2026-12-18)

| Tema | Decisão |
|---|---|
| Card #24 | É a silhueta da casa no fundo. Esta spec cobre os cards #7 e #24 |
| Silhuetas | SVG vetorial de uma cor, desenhado por script (como `tool/gen_badge_icons.py`), a partir dos ícones de `assets/houses/` |
| Geistoid × Padrão | O Padrão fica como hoje. O tema Geistoid tem silhueta e paleta própria (mais escura, primária lilás espectral, destaque laranja da carta Darklamp) |
| Perfil de outro jogador | A tela `/player` inteira usa o tema do dono do perfil; o resto do app segue o tema de quem está usando |
| Liberação | Loja nesta spec |
| Saldo | **Derivado**: ganho = soma dos marcos, recalculada dos dados; gasto = soma dos preços dos temas possuídos; saldo = ganho − gasto. Nada de saldo gravado. Sem Cloud Functions: um usuário técnico conseguiria burlar, aceito por ser só cosmético |
| Marcos | A cada N decks, torneio jogado, pódio em torneio e torneio organizado |
| Retroativo | Sim: quem já atingiu marcos chega na loja com as moedas |
| Saldo negativo | Se o ganho cair abaixo do gasto (o jogador perdeu decks), os temas comprados ficam e o saldo mostra 0 |
| Moeda | **Star Æmber**: Æmber cósmico e cristalino, no traço dos ícones do app |
| Loja | Item "Temas" em `/settings`; é lá também que se escolhe o tema ativo |
| Novidades | Lista fixa no app, traduzida nos 3 idiomas, uma entrada por spec (01 até esta) |
| Telas do protótipo | Perfil, Decks globais, Página do deck, Torneios e Configurações, nos 8 temas (Padrão + 7 casas) |
| Saurian e Shadows | Entram na primeira leva de temas, junto com as outras 5 casas |
| Alcance do tema | **Interface inteira**: superfícies, bordas, sombras e textos também seguem o tema. Exige centralizar as ~370 cores fixas (38 arquivos) em tokens de tema. As cores com significado continuam fixas (ver Paletas) |
| Silhuetas | As 7 conferidas lado a lado com o ícone original e aprovadas |
| Paletas e economia | Aprovadas como estão no protótipo (2026-12-18) |
| Troca de tema | **Na hora**, sem reabrir o app (ver "Troca de tema na hora") |
| Marcos de torneio | Quem desistiu no meio ganha o "torneio jogado"; o mínimo de 4 do "torneio organizado" conta jogadores com e sem conta |
| Perfil de outro jogador | Selo com o ícone da casa e o nome do tema ("Tema Untamed") sob o nome |
| Novidades | Tela "Novidades", cada entrada com a data |
| Saldo de Star Æmber | Só em Configurações (item "Temas" e loja) |
| Telas antes do login | Login, cadastro e completar perfil usam o último tema do aparelho (cache local). Aparelho novo ou depois de sair da conta: Padrão. A splash é nativa (`flutter_native_splash`, aparece antes do Flutter rodar) e fica sempre no Padrão |

## Paletas, economia e dados

### Paletas

Ver a página "Visão geral" do protótipo. As cores com significado **não** mudam com o tema: faixas do SAS, Top x%, sinergia/antissinergia, ícones de estatística, badges, raridade das cartas, Selado e pontos do torneio.

### Economia

| Marco | Star Æmber |
|---|---|
| A cada 10 decks que o jogador tem hoje | +10 |
| Torneio encerrado em que jogou com conta (desistir no meio também conta) | +5 |
| Pódio (só quando o torneio distribui pontos: 4+ contas e 3+ rodadas) | 1º +15, 2º +10, 3º +5 |
| Torneio encerrado que organizou, com 4+ jogadores (com ou sem conta) | +10 |

Preços: Padrão grátis, Geistoid 30, demais 40 (total 270).

### Troca de tema na hora

Sai quase de graça, porque a interface inteira já vai precisar ler as cores do `context`:

- As cores viram um `ThemeExtension` (`ForgeTheme`) dentro do `ThemeData` de cada tema. Os widgets leem `Theme.of(context).extension<ForgeTheme>()` (atalho `context.fb`) no lugar de `DeckColors`, `TColors` e dos `Color(0x...)` fixos.
- Um `ValueNotifier` com o tema ativo envolve o `MaterialApp` (`ValueListenableBuilder`). Ao trocar, o `MaterialApp` reconstrói e o `AnimatedTheme` interno faz a transição; telas já abertas na pilha também mudam.
- `/player` envolve a tela num `Theme(data: temaDoDono)`, sem mexer no tema global.
- O tema ativo fica em cache local (`shared_preferences`, hoje só dependência transitiva: entra como direta) para abrir o app já no tema certo, antes de o Firestore responder.
- Atenção na refatoração: widgets `const` com cor fixa deixam de ser `const`; as cores com significado (`sasTier`, sinergia, raridade, badges) continuam estáticas.

### Dados (rascunho)

- `profiles/{uid}` ganha `theme` (string, tema ativo) e `owned_themes` (lista). Precisam ser públicos para `/player` mostrar o tema do dono. Regras: só IDs de tema válidos; `theme` precisa estar em `owned_themes` ou ser `padrao`; ambos opcionais para não quebrar versões antigas.
- Ganho calculado no cliente a partir de: `decks where user_email ==`, `tournaments where player_uids array-contains` (status `finished`, inclusive com `dropped`), `awards[uid]` e `tournaments where owner_uid ==` (o total de jogadores, com e sem conta, vem de `players`; vale guardar um contador no torneio para não ler a subcoleção).

## Plano de implementação

Planejado com o Opus, implementado com o Sonnet (CLAUDE.md), em 3 fases **sequenciais**. Nenhuma fase faz commit. Cada fase termina com `flutter analyze` e `flutter test` limpos (a falha conhecida de `test/widget_test.dart`, débito 17, não conta).

### Paletas (tokens)

Valores exatos do protótipo. Os nomes dos tokens são os da extensão `ForgeTheme`. O Padrão reproduz as cores atuais do app.

| Token | Uso | Padrão | Geistoid | Redemption | Sanctum | Skyborn | Untamed | Saurian | Shadows |
|---|---|---|---|---|---|---|---|---|---|
| `top` | Topo do gradiente de fundo | `#7323FF` | `#46278A` | `#9E1F2A` | `#1D58C8` | `#2A6EA6` | `#1E7A44` | `#0F7F74` | `#353A4E` |
| `base` | Fundo (scaffold) e fim do gradiente | `#1C1B22` | `#14121B` | `#1B1617` | `#131824` | `#111921` | `#121A15` | `#111A1A` | `#121318` |
| `surface` | Cards e superfícies | `#2A2930` | `#221F2D` | `#2B2223` | `#1E2536` | `#1D2934` | `#1E2A22` | `#1D2A29` | `#1E2028` |
| `sunken` | Superfície rebaixada (rodapé do card, campos) | `#25232D` | `#1C1A26` | `#241D1E` | `#192030` | `#18232D` | `#19241D` | `#182322` | `#191B22` |
| `btn` | Botões e chips neutros | `#39364B` | `#332E47` | `#3E3031` | `#2B3550` | `#293948` | `#2A3A2F` | `#273A38` | `#2C2F3B` |
| `ink` | Contorno dos cards | `#1B1020` | `#0D0A14` | `#140B0C` | `#0A0F1A` | `#091017` | `#09110C` | `#091110` | `#08090C` |
| `shadow` | Sombra sólida dos cards | `#15121C` | `#0A0810` | `#110A0B` | `#080C15` | `#070E14` | `#070F0A` | `#070E0D` | `#060709` |
| `hdr` | Início do gradiente do cabeçalho do card | `#3E3358` | `#3B2D63` | `#5A282D` | `#2A3E6E` | `#2D4E6A` | `#2C5236` | `#22504B` | `#393D50` |
| `divider` | Divisórias e bordas finas | `#3E3A4E` | `#3A3452` | `#4A393A` | `#34405C` | `#324657` | `#344A3B` | `#324948` | `#353845` |
| `text` | Texto | `#ECEAF2` | `#ECE8F7` | `#F2E9E7` | `#E9EDF6` | `#E8EEF2` | `#E8F0EA` | `#E7F1EF` | `#E9EAF0` |
| `title` | Títulos (Cinzel) | `#F6EEDB` | `#F0E8FF` | `#FFF1E4` | `#FFF5D8` | `#F5EBD6` | `#F3F0DA` | `#F7EFD6` | `#F6ECCF` |
| `muted` | Texto secundário | `#C4BFD6` | `#BEB5D9` | `#D9C5C3` | `#B8C5DE` | `#BCCEDA` | `#BED3C3` | `#BCD5D1` | `#BEC0CD` |
| `primary` | Primária | `#B692F6` | `#C7AEFF` | `#F27467` | `#86B4FF` | `#6ACDE8` | `#6FD69A` | `#45D1BC` | `#F2B632` |
| `onPrimary` | Texto sobre a primária | `#1C1B22` | `#14121B` | `#1B1617` | `#101828` | `#0E1A22` | `#0F1C14` | `#0D1A19` | `#141418` |
| `secondary` | Destaque (contagem de decks, ícones de ação) | `#FFB800` | `#FF9F43` | `#F4C95D` | `#F5C542` | `#F2913D` | `#FF8A3D` | `#E9B93A` | `#9AABFF` |
| `strong` | Pílulas fortes (ex.: rodada) | `#8347E6` | `#7448D8` | `#C23A3A` | `#3B6FD9` | `#2B86B5` | `#2E9E5E` | `#1C9786` | `#4B4FA8` |
| `action` | Botões de ícone de ação (era #8A109F) | `#8A109F` | `#6D3FCF` | `#B0303A` | `#2F5FC4` | `#21739E` | `#238450` | `#167F71` | `#43479A` |
| `navBg` | Fundo da navbar | `rgba(50,49,52,0.95)` | `rgba(36,32,50,0.95)` | `rgba(48,38,39,0.95)` | `rgba(32,40,58,0.95)` | `rgba(30,43,54,0.95)` | `rgba(31,44,36,0.95)` | `rgba(30,44,43,0.95)` | `rgba(32,34,43,0.95)` |
| `navIcon` | Ícone inativo da navbar | `#9D6BF2` | `#A88CF0` | `#E3877E` | `#6F9DEF` | `#5DB6D4` | `#5BC387` | `#41BBA9` | `#C9A240` |
| `navActive` | Pílula do item ativo da navbar | `rgba(138,80,238,0.25)` | `rgba(199,174,255,0.22)` | `rgba(242,116,103,0.22)` | `rgba(134,180,255,0.22)` | `rgba(106,205,232,0.2)` | `rgba(111,214,154,0.2)` | `rgba(69,209,188,0.2)` | `rgba(242,182,50,0.2)` |
| `symColor` | Cor da silhueta | — | `#C7AEFF` | `#FFF1E4` | `#F5C542` | `#F5EBD6` | `#6FD69A` | `#F7EFD6` | `#C9CBD6` |
| `symOp` | Opacidade da silhueta | — | `0.11` | `0.08` | `0.09` | `0.09` | `0.1` | `0.09` | `0.09` |
| `ring` | Gradiente do anel do avatar | `#F7C548 → #B692F6 → #5A3BA8` | `#FF9F43 → #C7AEFF → #46278A` | `#F4C95D → #F27467 → #7A1820` | `#F5C542 → #86B4FF → #1D4FA8` | `#F2913D → #F5EBD6 → #2A6EA6` | `#FF8A3D → #6FD69A → #1E7A44` | `#E9B93A → #45D1BC → #0F7F74` | `#F2B632 → #C9CBD6 → #2C2F3B` |

Cores com significado ficam **fora** dos tokens e iguais em todos os temas: `sasTier`, `DeckColors.positive/negative` (sinergia/antissinergia), raridade das cartas, `BadgeTier`, `FeedbackCategory`, tiers do selado, status das mesas (`MatchStatusPill`), pontos do torneio (`#F7C548`) e o selo "Selado".

### Assets (já gerados)

- `assets/icons/themes/<casa>.svg`: silhuetas de uma cor (branco), pintadas no app com `ColorFilter.mode(symColor, BlendMode.srcIn)`. Casas: geistoid, redemption, sanctum, skyborn, untamed, saurian, shadows.
- `assets/icons/themes/star_aember.svg`: ícone da Star Æmber.
- Gerador: `tool/gen_theme_icons.py` (não editar os SVGs à mão).
- Falta registrar `assets/icons/themes/` no `pubspec.yaml`.

### Fase 1: fundação (tema, troca na hora, dados)

1. `lib/theme/forge_theme.dart`: `enum HouseTheme` (`padrao`, `geistoid`, `redemption`, `sanctum`, `skyborn`, `untamed`, `saurian`, `shadows`; com `id` igual ao nome, rótulo, preço em Star Æmber, asset da silhueta e asset do ícone da casa) e `class ForgeTheme extends ThemeExtension<ForgeTheme>` com os tokens da tabela (`copyWith`/`lerp`). `ThemeData buildTheme(HouseTheme)` monta o `ThemeData` (mesma estrutura do `geistoidTheme` atual, com `colorScheme`, `scaffoldBackgroundColor`, `elevatedButtonTheme`, `inputDecorationTheme` e o que mais precisar) e anexa a extensão. Extensão de contexto `context.fb` → `ForgeTheme`.
2. `lib/theme/theme_controller.dart`: `ThemeController` (singleton com `ValueNotifier<HouseTheme>`), que lê e grava o tema em cache local (`shared_preferences`, entra como dependência direta) e expõe `apply(HouseTheme)`, `loadCached()` e `reset()` (logout volta ao Padrão e limpa o cache).
3. `main.dart`: `await ThemeController.instance.loadCached()` antes do `runApp`. `ForgeBaseApp`: `ValueListenableBuilder` em volta do `MaterialApp`, com `theme: buildTheme(tema)`. Remover o `geistoidTheme` inline.
4. `CustomBackground` (`background.dart`): gradiente `top → base` (até o centro, como hoje) e a silhueta da casa por cima: `Positioned(top: 28, right: -58)`, 300×300, girada −12°, com a opacidade e a cor do tema. O Padrão não tem silhueta.
5. `ForgebaseCrystalNavigationBar`: `navBg`, `navIcon`, `navActive` e `primary` do tema.
6. Dados:
   - `profiles/{uid}` ganha `theme` (string) e `owned_themes` (lista de string), opcionais. `firestore.rules` (`validProfile`): adicionar as duas chaves no `hasOnly`; `theme` em `['padrao','geistoid','redemption','sanctum','skyborn','untamed','saurian','shadows']`; `owned_themes` com `hasOnly` na mesma lista (sem `padrao`) e `size() <= 7`; `theme == 'padrao' || theme in owned_themes`. **Não** publicar as regras: o dev publica depois de revisar.
   - `syncProfile` não pode apagar nem reescrever `theme`/`owned_themes` (o `set` com `merge` já preserva; conferir que o perfil novo não precisa deles).
   - `lib/utils/star_aember.dart`: lógica **pura** (sem Firebase) de ganho, gasto e saldo, testável: `earned(deckCount, played, podiums, organized)`, onde played = torneios encerrados com o `uid` em `player_uids` (desistentes contam), podiums = lugar (1, 2, 3) derivado de `awards[uid]` (o maior valor do mapa é o 1º, depois 2º e 3º), organized = torneios encerrados com `owner_uid == uid` e 4+ jogadores na subcoleção `players` (contar com `count()` de agregação, com e sem conta). Valores: +10 a cada 10 decks, +5 por torneio jogado, pódio 15/10/5, +10 por organizado. `spent(owned)` = soma dos preços (Geistoid 30, demais 40). `balance = max(0, earned − spent)`.
   - `StarAemberService` (Firestore): busca os dados acima e devolve um resumo (ganho por marco, gasto, saldo e progresso até o próximo marco de decks). `buyTheme(HouseTheme)`: confere o saldo e grava `owned_themes` (`arrayUnion`) + `theme` + `updated_at`. `setTheme(HouseTheme)`: só se possuir ou for Padrão. Ambos também chamam `ThemeController.apply`.
   - Ao entrar (login, Google, abertura de `/user`), ler `profiles/{uid}.theme` e aplicar (se for diferente do cache). Logout: `ThemeController.reset()`.
7. Testes: `test/star_aember_test.dart` (marcos, pódio por valor de `awards`, saldo nunca negativo, retroativo) e `test/forge_theme_test.dart` (todo `HouseTheme` gera `ThemeData` com a extensão; Padrão reproduz as cores atuais).

### Fase 2: telas novas e ajustes de fluxo

Telas novas já nascem usando `context.fb`.

1. `/settings`: item **Temas** (ícone de paleta na primária, nome do tema ativo e chip com o saldo de Star Æmber) e item **Novidades** (ícone de estrela no destaque, selo "Novo" enquanto a entrada mais recente não foi vista: guardar o número da última spec vista em `shared_preferences`). Refatorar as cores fixas desta tela.
2. `/themes` (`ThemesPage`, sem navbar): saldo de Star Æmber + link "Como ganhar" para `/star-aember`; grade 2 colunas com os 8 temas (prévia com gradiente, silhueta, ícone da casa e 3 bolinhas: primária, destaque, superfície; status Em uso / Adquirido / preço). Tocar abre uma folha com a prévia grande, a descrição e a ação: "Usar tema", "Comprar por N Star Æmber", "Faltam N Star Æmber" (desabilitado) ou "Tema em uso". Comprar pede confirmação, grava e aplica na hora. Guarda contra toque duplo.
3. `/star-aember` (`StarAemberPage`, sem navbar): saldo grande, "ganhas · gastas · disponíveis", progresso até o próximo marco de decks, "Suas conquistas" (linhas com o valor de cada marco) e "Como ganhar" (tabela dos marcos).
4. `/news` (`NewsPage`, sem navbar): linha do tempo das specs 01–12, da mais nova para a mais antiga, cada uma com título, data e uma frase (textos do protótipo, página "Loja e novidades"). Lista fixa em `lib/utils/changelog.dart` (número, data, chave de tradução). Ao abrir, marca a mais recente como vista.
5. `/player`: lê `theme` do perfil do dono e envolve a tela num `Theme(data: buildTheme(temaDoDono))`; o fundo, a silhueta e todas as cores seguem esse tema. Selo "Tema <Casa>" (ícone da casa + nome na primária) abaixo do nome, só quando o tema não é o Padrão. Refatorar as cores fixas desta tela.
6. Rotas novas em `forgebase.dart` e na tabela de rotas do `00-project-context.md`.
7. Traduções nos 3 idiomas (com BOM): seções novas `THEMES` (loja, nomes e descrições dos temas, Star Æmber, marcos, compra) e `NEWS` (títulos e frases do changelog), mais as chaves novas de `SETTINGS`.

### Fase 3: interface inteira (refatoração das cores fixas)

Trocar as cores fixas restantes (~370 `Color(0x...)` em 38 arquivos, mais `DeckColors` e `TColors`) por tokens de `context.fb`, exceto as cores com significado (lista acima). `DeckColors` e `TColors` mantêm só as cores com significado; os tokens neutros saem deles. Widgets `const` que dependiam de cor fixa deixam de ser `const`.

- Arquivos com mais cores: `deck.dart`, `sealed_deck_widgets.dart`, `admin_feedbacks.dart`, `admin_feedback_detail.dart`, `tournament_widgets.dart`, `tournament.dart`, `match_card.dart`, `feedback.dart`, `deck_format.dart`, `user.dart`, `about.dart`.
- Pode rodar em 2 agentes em paralelo com arquivos **disjuntos**: (a) decks e perfil (`card.dart`, `deck.dart`, `user.dart`, `home.dart`, `search.dart`, `badges.dart`, `profile_header.dart`, `featured_badge.dart`, `sort_bar.dart`, `house_avatar.dart`, `stat_icon.dart`, `card_image_dialog.dart`, `deck_picker_sheet.dart`, `dok_sync.dart`, `sync_select.dart`, `edituser.dart`, login/cadastro/complete_profile, `about.dart`, `mastervault.dart`, `idscanner.dart`, `forgebase_action_icon_button.dart`, `button_no_outline.dart`, `password_field.dart`, `search_dialog.dart`, `dashed_border.dart`) e (b) torneios e feedback (`tournament*.dart`, `tournaments.dart`, `match_card.dart`, `report_sheet.dart`, `standings_table.dart`, `fee_card.dart`, `sealed_deck_widgets.dart`, `tournament_widgets.dart`, `feedback.dart`, `admin_feedback*.dart`).
- Ao fim, conferir com `grep "Color(0x" lib` que só restam cores com significado e as das paletas.

### Fechamento

- Atualizar `00-project-context.md`: stack (tema e `shared_preferences`), estrutura (`lib/theme/`, `assets/icons/themes/`, `tool/gen_theme_icons.py`), rotas novas, componentes, modelo de `profiles` (campos novos), regras, seções de tradução e guardrail de UI ("use `context.fb`, nunca `Color(0x...)` para cor neutra").
- Atualizar o status desta spec e a entrada 12 do changelog com a data de entrega.

## Questões em aberto

Nenhuma.

## Notas da implementação

- Token derivado `subtle` (`Color.lerp(muted, base, 0.16)`): substitui o antigo `DeckColors.textMuted` (`#A9A4BC`) e mantém o Padrão praticamente idêntico.
- Aproximações no Padrão: cinzas de texto `#B7B2C6`, `#C9C2DE`, `#B9B5C8`, `#8F8AA3` e `#6F6A82` foram para `muted`; bordas `#34313F`, `#4A4660`, `#6E6886`, `#3A3746` e afins foram para `divider`; o topo do gradiente de `/deck` (`#2B1F4A`) virou `Color.lerp(base, top, 0.17)`.
- `DeckColors` ficou só com `positive`/`negative`; `TColors` só com `gold`, `green` e `red`.
- Os textos da entrada 12 de Novidades usam a data 2026-12-18: ajustar na entrega.
- Teste em aparelho (2026-12-18): `CustomBackground` passou a aceitar altura infinita (a tela de Configurações ficava em branco dentro do `SingleChildScrollView`); o Padrão não mostra ícone de casa na loja (`HouseTheme.houseAsset` é nulo); o ícone da Star Æmber usa as cores próprias do SVG, sem tingimento.
