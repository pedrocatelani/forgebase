# 04 · Cartas do deck, rebuild, dono do deck e ajustes

Status: **aprovado para implementação**
Depende de: [03-redesign-card-deck-sobre.md](03-redesign-card-deck-sobre.md) (mesma branch, `feat/redesign-card-deck-about`)

## Objetivo

1. Abrir a imagem de uma carta ao tocar no nome dela, na página de estatísticas.
2. Salvar mais dados de cada carta (raridade, marcas e bônus) e mostrá-los na lista de cartas.
3. Botão **Reconstruir** na página de estatísticas: só o dono vê. Ele baixa o deck da DoK de novo e regrava tudo, inclusive os dados novos das cartas.
4. Mostrar o **nome do dono** na página de estatísticas.
5. Corrigir três problemas vistos no aparelho: os cantos do card, as legendas do radar e o aviso de 16 KB.

## Contexto que já existe

- `houses[].cards[].url` (`cardTitleUrl` da DoK) é salvo desde o primeiro parser (commit `34b5fe8`, maio/2025). A imagem não depende do rebuild: o rebuild só serve para trazer os campos novos.
- `saveOrUpdateDeck` só regrava quando `lastSasUpdate` muda. Por isso decks antigos nunca recebem campos novos pela sincronização.
- Regras do Firestore (spec 01): o dono pode atualizar o próprio deck mantendo `user_email`. Os campos novos não exigem mudar as regras.

## 1. Dados novos das cartas (`DoKApi.deckParse`)

Cada carta em `houses[].cards[]` passa a ter estes campos, além de `title` e `url`. Todos têm fallback, porque a resposta da DoK pode não trazê-los.

| Campo | Origem DoK | Tipo / fallback |
|---|---|---|
| `rarity` | `rarity` | string / `''` (`Common`, `Uncommon`, `Rare`, `Special`, …) |
| `maverick` | `maverick` | bool / `false` |
| `anomaly` | `anomaly` | bool / `false` |
| `legacy` | `legacy` | bool / `false` |
| `enhanced` | `enhanced` | bool / `false` |
| `bonusAember` | `bonusAember` | int / `0` |
| `bonusCapture` | `bonusCapture` | int / `0` |
| `bonusDamage` | `bonusDamage` | int / `0` |
| `bonusDraw` | `bonusDraw` | int / `0` |
| `bonusDiscard` | `bonusDiscard` | int / `0` |

Os decks salvos ou sincronizados a partir de agora recebem os campos novos. Decks antigos só os recebem pelo rebuild. A leitura precisa tolerar os campos ausentes.

## 2. Ícones de bônus

Já gerados em `assets/icons/stats/{medal,flat}/` pelo `tool/gen_stat_icons.py`:

| Bônus | Arquivo |
|---|---|
| Æmber | `aember_bonus.svg` (já existia) |
| Captura | `bonus_capture.svg` |
| Dano | `bonus_damage.svg` |
| Compra | `bonus_draw.svg` |
| Descarte | `bonus_discard.svg` |

Na lista de cartas, use a versão chapada (`flat/`) com 16 px. Como esses ícones não são traits do deck, não entram no `StatTrait`: crie um `enum CardBonus` em `stat_icon.dart` com `field`, `file` e `labelKey`, e um `BonusIcon(bonus, {size})` que segue a mesma regra de pasta do `StatIcon`.

## 3. Lista de cartas da página de estatísticas

Cada casa continua expansível (spec 03). Cada carta passa a ser uma linha com no mínimo 40 px de altura e área de toque na linha inteira:

- **Ponto de raridade** de 8 px à esquerda: Common `#A9A4BC`, Uncommon `#4FB0F0`, Rare `#FFC23D`, Special `#D76BE8`. Some quando a raridade é desconhecida.
- **Título** em 13 px, com reticências se não couber.
- **Marcas** à direita do título, como chips pequenos (10 px bold, raio 4, contorno 1 px na cor do texto): `M` maverick (`#FF8A73`), `A` anomaly (`#D76BE8`), `L` legacy (`#4FB0F0`), `E` enhanced (`#7BD66A`). Cada chip tem um rótulo de acessibilidade com o nome completo.
- **Bônus** no fim da linha: para cada bônus maior que 0, o `BonusIcon` de 16 px, repetido N vezes até 3; acima de 3, um ícone seguido de `×N`.
- **Toque**: abre o visualizador de imagem (seção 4). Sem `url`, a linha não é tocável e não mostra o ícone de imagem.
- Um ícone `Icons.image_outlined` de 16 px em `textMuted`, logo antes dos bônus, indica que a carta tem imagem.

Quando o deck não tem os campos novos (a primeira carta não tem `rarity`) e o usuário é o dono, aparece acima das casas uma faixa discreta: "Reconstrua o deck para ver raridade, marcas e bônus das cartas." (`DECK.REBUILD_HINT`).

## 4. Visualizador de imagem da carta

`lib/components/card_image_dialog.dart` com `showCardImage(context, title, url)`:

- `Dialog` com fundo transparente, a imagem centralizada e o título da carta abaixo em Cinzel 16, `textTitle`.
- `Image.network(url)` dentro de `InteractiveViewer` (zoom de 1x a 4x), com `loadingBuilder` (um `CircularProgressIndicator` numa caixa com a proporção da carta, 63:88) e `errorBuilder` com a mensagem `DECK.CARD_IMAGE_ERROR`.
- Botão fechar de 44×44 no canto, com rótulo de acessibilidade. Tocar fora também fecha.
- Usa só `Image.network`, sem plugin nativo, para funcionar no Android e no Windows.

## 5. Rebuild de um deck

Em `FirebaseColletion`, criar `Future<bool> rebuildDeck(String deckId, String userEmail, BuildContext context)`:

1. Lê a API Key do usuário (`getApiKey`).
2. Chama `DoKApi().getStatistics(deckId, apiKey)`.
3. Com status 200, regrava o documento com `insertDeck(userEmail, deckId, deck)` mais `owner_name` (seção 6). O `set` sobrescreve o deck inteiro, o que é intencional.
4. Mostra uma snackbar de sucesso (`FIREBASE.DECK_REBUILT`) ou de erro (`FIREBASE.DECK_REBUILD_ERROR`, com o status) e devolve se deu certo.

Na página de estatísticas:

- Um botão "Reconstruir" (`DECK.REBUILD`, com `Icons.refresh`) aparece no cabeçalho, à direita do nome, **só quando** `deck['user_email'] == FirebaseAuth.instance.currentUser?.email`. Mínimo de 44×44.
- Durante o rebuild, o botão vira um `CircularProgressIndicator` pequeno e fica desabilitado.
- Se der certo, recarrega o deck do Firestore e redesenha a página.

## 6. Nome do dono

O nome de exibição fica no Firebase Auth (`displayName`), que um usuário não consegue ler sobre outro. A regra de `users` também não permite outros campos nem leitura por terceiros. Por isso o nome passa a ser gravado **no próprio deck**:

- Campo novo `owner_name` (string) em `decks/{id}`, gravado com o `displayName` do usuário atual em `insertDeck`. `insertDeck` passa a receber o nome, ou lê `FirebaseAuth.instance.currentUser?.displayName` (`''` quando nulo). Isso cobre cadastro, sincronização, reivindicação de deck abandonado e rebuild.
- `saveDeck`, no caminho de reivindicação (o update de `user_email`), também grava `owner_name`.
- `unlinkDecksUser` (exclusão de conta) passa a gravar `owner_name: ''` junto com `user_email: ''`.
- **Preenchimento automático de decks antigos e troca de nome**: criar `Future<void> syncOwnerName(String userEmail, String name)`, que busca os decks com `user_email == userEmail` e faz `update({'owner_name': name})` em lote (`WriteBatch`), só nos documentos em que o valor é diferente. Chamar:
  - na `UserPage`, depois de carregar os decks do usuário (ela já faz essa consulta: reaproveite o resultado e evite uma segunda leitura);
  - em `AuthService`, depois de `updateDisplayName`, quando o nome muda.
- Na página de estatísticas, abaixo da expansão: `Icons.person_outline` de 14 px e "{owner_name}" em 12 px `textMuted`. Sem nome, o texto é `DECK.OWNER_UNKNOWN`. Deck abandonado (`user_email == ''`) mostra `DECK.OWNER_NONE`.
- Com isso, o nome do dono fica legível para qualquer usuário logado, como o resto do deck. Isso é esperado, porque o ranking é público dentro do app.

## 7. Ajustes visuais

### 7.1 Cantos do card (`CardWidget`)

O `clipBehavior` do container decorado recorta os filhos pelo contorno externo, e a faixa superior pinta por cima da borda nos cantos. Correção: o container externo fica só com a decoração (cor, borda 2 px `ink`, raio 18 e sombra), sem `clipBehavior`, e o conteúdo vai dentro de um `ClipRRect` com raio 16 (18 menos a borda).

### 7.2 Legendas do radar

As legendas da metade de cima sobrepõem o gráfico. A nova regra posiciona o **centro do ícone** a uma distância de raio + 24 do centro:

- **Eixos de cima** (Æmber no topo, Ctrl. Æ no alto à direita e Disrupção no alto à esquerda): o texto fica **acima** do ícone.
- **Eixos de baixo** (Ctrl. criat., Poder e Eficiência): o texto fica **abaixo** do ícone, como hoje.

Assim as metades de cima e de baixo espelham uma à outra no eixo horizontal. Ajustar o tamanho do quadro do radar para nada ser cortado: altura = largura + 24.

### 7.3 Aviso de 16 KB (Android 15+)

Medição no APK de release (`flutter build apk --release`, arm64), com `llvm-objdump -p` nos segmentos LOAD:

| Biblioteca | Alinhamento | Origem |
|---|---|---|
| `libflutter.so`, `libapp.so` | 64 KB, OK | Flutter |
| `libdatastore_shared_counter.so` | 16 KB, OK | androidx.datastore |
| `libbarhopper_v3.so` | **4 KB, falha** | ML Kit (via `mobile_scanner` 3.5.7) |
| `libimage_processing_util_jni.so` | **4 KB, falha** | CameraX (via `mobile_scanner` 3.5.7) |

`libVkLayer_khronos_validation.so` e o "erro desconhecido" das outras bibliotecas só aparecem no build de **debug**, que não vai para a loja. O zip (`zipalign -c -P 16`) já está OK.

Correção:

1. Atualizar `mobile_scanner` para `^7.5.0` e migrar `lib/pages/idscanner.dart` para a API nova (`MobileScannerController`, `onDetect` com `BarcodeCapture`). O comportamento deve ser mantido: pegar os últimos 17 caracteres do QR sem hífen e manter a entrada manual de ID.
2. Remover a dependência `camera`, que não é importada em nenhum arquivo de `lib/`.
3. Se o Gradle pedir, subir a versão do Kotlin ou do AGP em `android/settings.gradle(.kts)`, e só o necessário.
4. Verificar de novo: `flutter build apk --release --target-platform android-arm64`, extrair `lib/arm64-v8a/*.so` e checar que todos os LOAD têm `2**14` ou mais. Registrar o resultado no relatório.

## Traduções novas

Em `pt-BR`, `en` e `es`:

```
DECK.REBUILD             Reconstruir | Rebuild | Reconstruir
DECK.REBUILD_HINT        Reconstrua o deck para ver raridade, marcas e bônus das cartas. | Rebuild the deck to see card rarity, marks and bonuses. | Reconstruye el mazo para ver rareza, marcas y bonificaciones de las cartas.
DECK.OWNER_UNKNOWN       Dono desconhecido | Unknown owner | Dueño desconocido
DECK.OWNER_NONE          Deck sem dono | Ownerless deck | Mazo sin dueño
DECK.CARD_IMAGE_ERROR    Não foi possível carregar a imagem. | Could not load the image. | No se pudo cargar la imagen.
DECK.CLOSE               Fechar | Close | Cerrar
DECK.MARK.MAVERICK / ANOMALY / LEGACY / ENHANCED   Maverick, Anomalia, Legado, Aprimorada | Maverick, Anomaly, Legacy, Enhanced | Maverick, Anomalía, Legado, Mejorada
DECK.BONUS.AEMBER / CAPTURE / DAMAGE / DRAW / DISCARD   Æmber, Captura, Dano, Compra, Descarte | Æmber, Capture, Damage, Draw, Discard | Æmber, Captura, Daño, Robo, Descarte
FIREBASE.DECK_REBUILT        Deck reconstruído! | Deck rebuilt! | ¡Mazo reconstruido!
FIREBASE.DECK_REBUILD_ERROR  Erro ao reconstruir o deck (status {status}). | Error rebuilding the deck (status {status}). | Error al reconstruir el mazo (status {status}).
```

`FIREBASE.DECK_REBUILD_ERROR` usa `namedArgs: {'status': ...}`, como as chaves `FIREBASE.*` existentes.

## Critérios de aceite

- `flutter analyze` sem avisos novos.
- Tocar numa carta com `url` abre a imagem com zoom, e falha de rede mostra a mensagem de erro.
- O dono vê "Reconstruir", e outro usuário não. Depois do rebuild, as cartas mostram raridade, marcas e bônus, e o deck continua com o mesmo dono.
- A página mostra o nome do dono. Depois de o dono abrir "Meus decks" uma vez, seus decks antigos passam a ter o nome. Trocar o nome no perfil atualiza os decks dele.
- Os cantos superiores do card aparecem inteiros.
- No radar, nenhuma legenda sobrepõe o gráfico.
- No APK de release arm64, todas as `.so` têm LOAD alinhado a pelo menos 16 KB, e o scanner de QR continua funcionando.

## Atualizações no contexto (`00-project-context.md`)

- Modelo de dados: os novos campos de carta em `houses[].cards[]` e `owner_name` em `decks`.
- Componentes: `card_image_dialog.dart`, `BonusIcon` e `CardBonus`.
- Stack: `mobile_scanner` 7.x e a remoção de `camera`.
- Dívidas: registrar que o rebuild é a forma de atualizar decks antigos com campos novos.
