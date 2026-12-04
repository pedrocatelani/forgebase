# 03 · Redesign: card de deck, estatísticas do deck e Sobre

Status: **aprovado para implementação**
Depende de: [02-icones-estatisticas.md](02-icones-estatisticas.md) (ícones, categorias e cores)
Protótipos aprovados (canvas "ForgeBase · Protótipos de front-end", https://claude.ai/artifact/DXF1SeKsx1NEPbQuHkWxPd):

| Tela | Protótipo |
|---|---|
| Card de deck (`CardWidget`) | **A4** |
| Estatísticas do deck (`DeckPage`) | **C** |
| Sobre (`AboutPage`) | **C** |

## Objetivo

Aplicar os três protótipos aprovados e os novos ícones de estatística. O `CardWidget` é alterado no próprio componente, então a mudança vale para todos os lugares que o usam: "Meus decks" (`user.dart`) e a lista global (`home.dart`). A API do componente (`CardWidget({required data})`) e o toque, que abre `/deck`, continuam iguais.

## Fora do escopo

- Mudanças no modelo de dados, na API da DoK ou no Firestore.
- Outras telas (login, cadastro, configurações, scanner).
- Trocar a fonte padrão do app: a Cinzel só entra nos títulos das telas tocadas aqui.

## Dependências e assets

- `flutter_svg`: desenha os ícones SVG (Android e Windows).
- `google_fonts`: fonte **Cinzel** nos títulos. Ela é baixada na primeira execução e fica em cache; enquanto não chega, aparece a fonte padrão.
- Assets já no repositório:
  - `assets/icons/stats/medal/*.svg`: medalhões, para tamanhos a partir de 24 px.
  - `assets/icons/stats/flat/*.svg`: versão de uma cor, para tamanhos abaixo de 24 px.
  - `tool/gen_stat_icons.py`: gera os dois conjuntos (`python tool/gen_stat_icons.py assets/icons/stats`).
- Declarar `assets/icons/stats/medal/` e `assets/icons/stats/flat/` em `flutter.assets` no `pubspec.yaml`.

## Paleta (tokens)

| Token | Valor | Uso |
|---|---|---|
| `ink` | `#1B1020` | Contornos e sombras duras do estilo cartunesco |
| `surface` | `#2A2930` | Fundo do card e dos blocos |
| `surfaceSunken` | `#25232D` | Rodapé do card |
| `textPrimary` | `#ECEAF2` | Texto principal |
| `textTitle` | `#F6EEDB` | Títulos em Cinzel |
| `textMuted` | `#A9A4BC` | Rótulos |
| `gold` | `#F7C548` / sombra `#C7861E` | Selo do SAS com 75 ou mais |
| `violet` | `#B692F6` / sombra `#5A3BA8` | Selo do SAS de 60 a 74 |
| `grey` | `#A9A4BC` / sombra `#6F6A82` | Selo do SAS abaixo de 60 |
| `positive` | `#8EE07E` | Sinergia |
| `negative` | `#FF8A73` | Antissinergia |

As cores por categoria estão na spec 02.

## Componentes novos

### `lib/components/stat_icon.dart`

- `enum StatCategory { aember, creature, speed, extras, cards, score }`, cada um com `color` (o tom claro da spec 02) e `labelKey`.
- `enum StatTrait`: um valor por campo do deck (`expectedAember`, `aemberControl`, `bonusAember`, `creatureControl`, `effectivePower`, `creatureProtection`, `efficiency`, `disruption`, `recursion`, `other`, `creatureCount`, `actionCount`, `artifactCount`, `upgradeCount`, `sas`, `aerc`, `synergy`, `antiSynergy`, `sasPercentile`). Cada valor guarda:
  - `field`: o nome do campo no Firestore (igual ao nome do enum);
  - `file`: o nome do SVG (`aember_expected`, `aember_control`, …; tabela na spec 02);
  - `category`;
  - `labelKey` e `shortLabelKey` (chaves de tradução, abaixo);
  - `radarMax` (só nos 6 traits do radar, abaixo).
- `StatIcon(trait, {size = 24})`: abaixo de 24 px usa `flat/`, a partir de 24 px usa `medal/`. Usa `SvgPicture.asset` com `semanticsLabel`.

### `lib/utils/deck_format.dart`

- `houseAsset(String name)`: devolve `assets/houses/<nome em minúsculas, só letras e números>.png`. Exemplo: "Star Alliance" vira `staralliance.png`. O código atual não tira o espaço, e esse é o bug que este helper corrige.
- `formatExpansion(String)`: `MASS_MUTATION` vira `MASS MUTATION`.
- `formatStat(BuildContext, num, {int decimals})`: vírgula decimal em `pt-BR` e `es`, ponto em `en`.
- `sasTier(num sas)`: devolve as cores do selo (`gold`, `violet` ou `grey`) a partir dos limites da paleta.
- `topPercent(num percentile)`: `max(1, round(100 − percentile))`.
- Todo campo numérico do deck pode vir `int`, `double` ou ausente: ler como `num` com fallback `0`.

### `lib/components/house_avatar.dart`

Ícone de casa redondo (`Image.asset(houseAsset(name))`) com `errorBuilder` que mostra um círculo `surface` com a inicial da casa. Parâmetros: `name`, `size`, `borderColor` opcional (para o efeito sobreposto).

## Card de deck: `CardWidget` (protótipo A4)

Arquivo: `lib/components/card.dart`. Substitui o layout atual por completo.

Moldura: `margin` 8 na horizontal e 8 na vertical, raio 18, fundo `surface`, borda 2 px `ink`, sombra dura `Offset(0, 5)` sem blur em `#15121C`, `clipBehavior` antialias. O `InkWell` cobre o card inteiro e chama `pushReplacementNamed('/deck', arguments: {"id": data["vaulId"]})`, como hoje.

1. **Faixa superior**: padding 8×14, gradiente horizontal `#3E3358` → `surface` e borda inferior 2 px `ink`.
   - Esquerda: as 3 casas com `HouseAvatar` de 34 px, borda 2 px `surface` e sobrepostas 9 px.
   - Direita: `formatExpansion(expansion)` em 11 px, espaçamento entre letras 1.5, cor `#C9C2DE`, com reticências se não couber.
2. **Miolo**: padding 12×14.
   - **Selo do SAS**: círculo de 78 px com borda 3 px `ink`, fundo na cor da faixa e sombra interna dura no canto inferior direito na cor de sombra da faixa. Dentro dele, um disco de 54 px com borda 3 px `ink`, fundo `#2B2638` e sombra interna dura `#18141F` no canto superior esquerdo. No disco vão o valor do SAS (Cinzel 22, bold, `#FFD467`) e "SAS" em 8 px. A sombra interna pode ser feita com círculos empilhados e deslocados; não precisa de `BoxShadow` inset.
   - À direita: o nome do deck (Cinzel 16, bold, `textTitle`, até 2 linhas, reticências) e, abaixo, o **mini card "Top x%"**: raio 8, borda 2 px `ink`, fundo na cor da faixa, sombra dura `Offset(0, 3)` em `ink`, com "TOP" em 10 px bold e `x%` em Cinzel 16 bold, ambos em `ink`. O mini card some quando `sasPercentile <= 0`.
3. **Rodapé**: fundo `surfaceSunken`, borda superior 2 px `ink`, padding 8 / 8 / 12. Seis colunas iguais com `StatIcon` de 30 px e o valor arredondado sem casas decimais (14 px bold), nesta ordem: `expectedAember`, `aemberControl`, `effectivePower`, `creatureControl`, `creatureProtection`, `disruption`.

Sem altura fixa: o card cresce com o nome em 2 linhas.

## Estatísticas do deck: `DeckPage` (protótipo C)

Arquivo: `lib/pages/deck.dart`. Mantém o carregamento (`GetInfo`), o loading e a navbar. Fundo: gradiente vertical `#2B1F4A` → `#1C1B22` até cerca de 22% da altura. `ListView` com padding 16 e 140 px livres embaixo, para a navbar.

1. **Cabeçalho**: nome do deck (Cinzel 17, `textTitle`) e a expansão formatada (12 px, `textMuted`).
2. **Conta do SAS**: bloco `surface` com raio 16, padding 14×10 e itens centralizados: `AERC` + `Sinergia` − `Antissin.` = selo `SAS`. Cada termo tem o valor em 22 px bold (sinergia em `positive`, antissinergia em `negative`, ambas sem sinal, porque o operador já aparece entre os termos) e o rótulo em 11 px. O selo final tem fundo na cor da faixa, texto `ink`, raio 12 e o valor em Cinzel 26. Abaixo do bloco, centralizado: "Top x% · percentil {valor com 1 casa}" em 12 px, que some quando o percentil é `<= 0`. Isso substitui o `substring(0, 4)` atual, que quebra com valores curtos.
3. **Perfil do deck**: título (Cinzel 16) e radar quadrado com a largura disponível.
   - `CustomPainter`: 3 hexágonos-guia (1/3, 2/3 e 3/3 do raio; os dois primeiros em `#34313F` 1 px, o externo em `#44404F` 1.2 px) e a forma do deck preenchida com `#B692F6` a 28%, borda `#B692F6` 2.2 px e cantos arredondados.
   - Seis eixos, começando no topo e seguindo no sentido horário: `expectedAember` (máx. 30), `aemberControl` (15), `creatureControl` (20), `effectivePower` (100), `efficiency` (15), `disruption` (8). Cada valor é `valor / máx`, limitado a 1.
   - Raio da forma: cerca de 30% da largura. Na ponta de cada eixo, a uma distância de raio + 34, fica um `StatIcon` de 30 px com a legenda "{rótulo curto} · **{valor}**" em 11 px, centralizada e sem quebra de linha.
4. **Casas**: título e uma linha por casa (`HouseAvatar` de 36 px, nome em 13 px bold, "{n} cartas" em `textMuted`). A linha é expansível e mostra a lista de `houses[i].cards[].title`. Os dados do deck não dizem o tipo de cada carta, por isso a divisão por tipo do protótipo virou essa lista. Abaixo das casas, uma linha com 4 contagens (`StatIcon` de 28 px + valor + rótulo): criaturas, ações, artefatos e melhorias.
5. **Todos os traits**: título e 10 linhas, cada uma com `StatIcon` de 20 px (chapado), rótulo completo em 14 px, categoria em 11 px `#8F8AA3` e valor em 15 px bold alinhado à direita (`formatStat` com 2 casas; `bonusAember` sem casas). Divisor de 1 px `#2E2C37`. Ordem: `expectedAember`, `aemberControl`, `bonusAember`, `creatureControl`, `effectivePower`, `creatureProtection`, `efficiency`, `disruption`, `recursion`, `other`.

Depois disso, `CardGradient` e `InfoCard` não são mais usados em lugar nenhum: remover os dois arquivos.

## Sobre: `AboutPage` (protótipo C)

Arquivo: `lib/pages/about.dart`. Fundo `#17161C` sem `CustomBackground`, `SafeArea` e `SingleChildScrollView` com padding 20 / 24 / 48.

1. Botão voltar de 44×44 (borda 1 px `#3A3746`, raio 12, `Icons.chevron_left`) que chama `pushReplacementNamed('/settings')`, porque a tela é aberta com `pushReplacementNamed`. Deve ter rótulo de acessibilidade.
2. **Abertura**: "FORGEBASE" (Cinzel 13, espaçamento 4, `#C9A24A`), título (Cinzel 34, `textTitle`) e subtítulo em 16 px `#C9C2DE`. Borda inferior 1 px `#5E4718`.
3. **Três capítulos** (I, II e III): numeral romano em Cinzel 28 `#C9A24A`, com 34 px de largura. Ao lado: título (Cinzel 18), meta em 12 px `#8F8AA3` e texto em 15 px `#B9B5C8` com altura de linha 1.65.
4. **Citação**: entre bordas de 1 px `#5E4718`, em Cinzel 20 `#FFD467`, centralizada.
5. **A equipe**: título em Cinzel 13 `#C9A24A` com espaçamento 3 e os 4 nomes (17 px), separados por divisores de 1 px `#2E2C37`. Os nomes não são traduzidos.
6. **Links**: mesmo título e 4 linhas com pelo menos 52 px de altura (texto em 16 px e "↗" em `#C9A24A`), que abrem a URL com `url_launcher`. Mantêm as URLs atuais.
7. **Rodapé**: "Fatec São José do Rio Preto" em 12 px `#6F6A82`, centralizado. O protótipo tinha um placeholder de versão; ele fica de fora.

Os textos passam a usar `easy_localization`. Hoje estão fixos em inglês.

## Traduções

Adicionar as chaves abaixo em `pt-BR.json`, `en.json` e `es.json`, mantendo a ordem alfabética do arquivo. Chaves já existentes não mudam.

```
DECK.PROFILE            Perfil do deck | Deck profile | Perfil del mazo
DECK.HOUSES             Casas | Houses | Casas
DECK.ALL_TRAITS         Todos os traits | All traits | Todos los rasgos
DECK.CARDS_IN_HOUSE     {} cartas | {} cards | {} cartas
DECK.TOP                Top | Top | Top
DECK.SAS_TOP            Top {}% · percentil {} | Top {}% · percentile {} | Top {}% · percentil {}
DECK.ANTI_SYNERGY_SHORT Antissin. | Anti-syn. | Antisin.
DECK.CATEGORY.AEMBER / CREATURE / SPEED / EXTRAS / CARDS / SCORE
    Æmber, Criaturas, Velocidade, Extras, Cartas, Nota
    Æmber, Creatures, Speed, Extras, Cards, Score
    Æmber, Criaturas, Velocidad, Extras, Cartas, Puntuación
DECK.TRAIT.<CAMPO_EM_SNAKE_MAIÚSCULO>   rótulo completo
    EXPECTED_AEMBER  Æmber esperado | Expected Æmber | Æmber esperado
    AEMBER_CONTROL   Controle de Æmber | Æmber control | Control de Æmber
    BONUS_AEMBER     Æmber bônus | Bonus Æmber | Æmber extra
    CREATURE_CONTROL Controle de criaturas | Creature control | Control de criaturas
    EFFECTIVE_POWER  Poder efetivo | Effective power | Poder efectivo
    CREATURE_PROTECTION Proteção | Protection | Protección
    EFFICIENCY       Eficiência | Efficiency | Eficiencia
    DISRUPTION       Disrupção | Disruption | Disrupción
    RECURSION        Recursão | Recursion | Recursión
    OTHER            Outros | Other | Otros
    CREATURE_COUNT   Criaturas | Creatures | Criaturas
    ACTION_COUNT     Ações | Actions | Acciones
    ARTIFACT_COUNT   Artefatos | Artifacts | Artefactos
    UPGRADE_COUNT    Melhorias | Upgrades | Mejoras
    SAS              SAS
    AERC             AERC base | Base AERC | AERC base
    SYNERGY          Sinergia | Synergy | Sinergia
    ANTI_SYNERGY     Antissinergia | Antisynergy | Antisinergia
    SAS_PERCENTILE   Percentil | Percentile | Percentil
DECK.TRAIT_SHORT.<CAMPO>   rótulo curto do radar
    EXPECTED_AEMBER Æmber | Æmber | Æmber
    AEMBER_CONTROL  Ctrl. Æ | Æ ctrl. | Ctrl. Æ
    CREATURE_CONTROL Ctrl. criat. | Creature ctrl. | Ctrl. criat.
    EFFECTIVE_POWER Poder | Power | Poder
    EFFICIENCY      Eficiência | Efficiency | Eficiencia
    DISRUPTION      Disrupção | Disruption | Disrupción
ABOUT.TITLE      Quatro amigos, um jogo e muitas chaves forjadas.
                 Four friends, one game and many forged keys.
                 Cuatro amigos, un juego y muchas llaves forjadas.
ABOUT.SUBTITLE   O ForgeBase existe para facilitar a vida de quem joga KeyForge. Obrigado por estar com a gente!
                 ForgeBase exists to make KeyForge players' lives easier. Thank you for staying with us!
                 ForgeBase existe para facilitar la vida de quienes juegan KeyForge. ¡Gracias por estar con nosotros!
ABOUT.CH1_TITLE / CH1_META / CH1_TEXT
    O projeto | DESDE 14 DE ABRIL DE 2025 | Começou como trabalho de faculdade de um grupo de quatro jogadores apaixonados e virou este app: cadastre seus decks, veja as estatísticas e compare no ranking.
    The project | SINCE APRIL 14, 2025 | It started as a college project by a group of four passionate players and became this app: register your decks, check their stats and compare them in the ranking.
    El proyecto | DESDE EL 14 DE ABRIL DE 2025 | Empezó como un trabajo universitario de un grupo de cuatro jugadores apasionados y se convirtió en esta app: registra tus mazos, consulta sus estadísticas y compáralos en el ranking.
ABOUT.CH2_TITLE / CH2_META / CH2_TEXT
    A GAS | DESDE 12 DE NOVEMBRO DE 2024 | O Genetic Algorithm Score nasceu do nosso TCC na Fatec São José do Rio Preto. É uma API aberta, ainda em desenvolvimento, que pontua decks com simulações de batalha a partir da API pública da Decks of KeyForge.
    GAS | SINCE NOVEMBER 12, 2024 | The Genetic Algorithm Score was born from our graduation project at Fatec São José do Rio Preto. It is an open, work-in-progress API that scores decks through battle simulations based on the public Decks of KeyForge API.
    GAS | DESDE EL 12 DE NOVIEMBRE DE 2024 | El Genetic Algorithm Score nació de nuestro trabajo de grado en la Fatec São José do Rio Preto. Es una API abierta, aún en desarrollo, que puntúa mazos con simulaciones de batalla a partir de la API pública de Decks of KeyForge.
ABOUT.CH3_TITLE / CH3_META / CH3_TEXT
    Quem somos | A COMUNIDADE | Nos conhecemos no primeiro ano da faculdade, descobrimos o KeyForge juntos e ajudamos a criar uma comunidade local. Queremos ver o jogo crescer cada vez mais na nossa região.
    Who we are | THE COMMUNITY | We met in our first year of college, discovered KeyForge together and helped build a local community. We want to see the game grow more and more in our region.
    Quiénes somos | LA COMUNIDAD | Nos conocimos en el primer año de la universidad, descubrimos KeyForge juntos y ayudamos a crear una comunidad local. Queremos ver el juego crecer cada vez más en nuestra región.
ABOUT.QUOTE      "Jogar, organizar torneios e contribuir com a pesquisa sobre o jogo."
                 "Playing, hosting tournaments and contributing to research on the game."
                 "Jugar, organizar torneos y contribuir a la investigación sobre el juego."
ABOUT.TEAM       A EQUIPE | THE TEAM | EL EQUIPO
ABOUT.LINKS      LINKS | LINKS | ENLACES
ABOUT.LINK_FORGEBASE  Repositório do ForgeBase | ForgeBase repository | Repositorio de ForgeBase
ABOUT.LINK_GAS        Repositório da GAS | GAS repository | Repositorio de GAS
ABOUT.LINK_DOK        API da Decks of KeyForge | Decks of KeyForge API | API de Decks of KeyForge
ABOUT.LINK_CHALLONGE  API do Challonge | Challonge API | API de Challonge
ABOUT.BACK       Voltar | Back | Volver
```

`DECK.CARDS_IN_HOUSE` e `DECK.SAS_TOP` usam argumentos posicionais (`translate(key, args: [...])`).

## Critérios de aceite

- `flutter analyze` sem novos avisos nos arquivos tocados.
- "Meus decks" e a lista global mostram o card A4. Tocar nele abre `/deck` com o mesmo ID.
- Deck com nome longo: o nome quebra em 2 linhas com reticências, e a expansão longa é cortada sem estourar a faixa.
- Deck com `sasPercentile` igual a 0 ou ausente: o mini card "Top" e a linha de percentil não aparecem, e a tela não quebra.
- Casa com nome composto ("Star Alliance") mostra o ícone certo. Casa desconhecida mostra o fallback com a inicial.
- A página do deck mostra a conta do SAS, o radar com 6 eixos, as casas expansíveis com os títulos das cartas, as 4 contagens e os 10 traits.
- O Sobre aparece em pt-BR, en e es conforme o idioma escolhido, e os 4 links abrem as URLs atuais.
- Nenhum `Icons.*` do Material nas estatísticas. Os ícones vêm de `StatIcon`.
- Nenhuma API exclusiva de mobile foi adicionada.

## Atualizações no contexto (`00-project-context.md`)

- Stack: `flutter_svg` e `google_fonts`.
- Componentes: entram `StatIcon`, `HouseAvatar` e o novo `CardWidget`; saem `CardGradient` e `InfoCard`.
- Estrutura: `assets/icons/stats/`, `tool/gen_stat_icons.py` e `lib/utils/deck_format.dart`.
- Glossário e estrutura: a regra do nome do asset de casa (minúsculas, só letras e números).
