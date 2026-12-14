# 09 · Perfil público, busca de contas e badges

Status: **implementado**, com as regras do Firestore publicadas e testado em aparelho (2026-12-14)
Branch: `feat/public-profile-badges`
Trello: [Sistema de Badges](https://trello.com/c/PMomH0ho/25-sistema-de-badges) e [Análise do perfil de outro usuário](https://trello.com/c/lCrYmasD/27-análise-do-perfil-de-outro-usuário)
Protótipo: [ForgeBase — Perfil público, busca e badges](https://claude.ai/artifact/PpZhNKThDcCm4uLzjLVAo2)

## Objetivo

1. Ver o perfil de outro jogador, com badges e decks, a partir do nome do dono na página do deck ou da busca em Decks globais.
2. Buscar por **Contas** ou **Decks**, com um seletor abaixo do campo.
3. Badges em 4 estágios, com uma **badge em exposição** no lugar do contador "Correntes" (fixo em `0`), que é aposentado.

## Diagnóstico

- **Não existe perfil público.** `users/{email}` só pode ser lido pelo dono e por admins, e guarda a `api_key`. O nome fica só no Firebase Auth, que o cliente não consegue consultar. É preciso uma coleção nova.
- **Só 2 das 6 badges têm dados hoje.** Decks e SAS saem da coleção `decks`. O app não tem torneios, trocas nem vendas, e a integração com a GAS ainda não foi feita.
- A busca atual carrega a coleção `decks` inteira (débito 4 do contexto).

## Decisão: torneios com implementação própria

**Os torneios serão registrados no ForgeBase, sem depender da API do Challonge.** Levantamento de 2026-12-14:

| Critério | API do Challonge (v2.1) | Master Vault | Própria |
|---|---|---|---|
| Serve para somar pontos do jogador? | Não há forma documentada de listar torneios em que ele só **participou**; a listagem traz os que ele **organizou** | `wins` e `losses` são do **deck**: passariam ao novo dono em uma troca | Sim |
| Custo e limite | 500 requisições por mês no plano grátis, para o app todo; acima disso, HTTP 429 ou plano pago | Sem contrato público | Cota do Firestore, já em uso |
| Segurança | O exemplo do fluxo de login envia `client_secret`, que não pode ficar no app; exigiria um backend | Sem login | Regras do Firestore |
| Esforço | Alto (backend + vínculo de contas) | Médio | Médio |

Fontes: [limites](https://challonge.apidog.io/), [listagem de torneios](https://challonge.apidog.io/list-tournaments-23619739e0.md), [autorização](https://challonge.apidog.io/authorization-1726705m0.md). O preço do plano pago e o suporte a PKCE não foram confirmados. No Master Vault, os campos foram vistos em um deck só, zerados.

O Challonge pode entrar depois só como link no cadastro do torneio (`bracket_url`), sem usar a API.

**Torneios ficam para a spec 10.** Direção: um admin registra o torneio e a colocação de cada jogador, e os pontos saem da colocação. O jogador não pode gravar os próprios pontos.

## Escopo por entrega

| Entrega | Conteúdo |
|---|---|
| **Esta spec** | Perfil público, busca, badge em exposição e tela de badges, com Decks e Top 5 SAS funcionando. As outras 4 aparecem acorrentadas em `/badges`, com "Em breve" |
| Spec 10 | Torneios próprios e badge de pontos |
| Depois | Trocas e vendas confirmadas pelos dois lados, com transferência do deck; GAS quando houver integração |

## Badges

### Estágios

| Estágio | Sufixo do arquivo | Quando |
|---|---|---|
| Acorrentado | `chained` | Antes do 1º marco |
| Não forjado | `unforged` | 1º marco |
| Æmber | `aember` | 2º marco |
| Æmber negro | `dark_aember` | 3º marco |

### Marcos

| Badge | Arquivo | Conta | Marcos | Situação |
|---|---|---|---|---|
| Decks | `decks` | Decks do perfil | 10 / 50 / 150 | Nesta spec |
| Top 5 SAS | `sas` | Soma do SAS dos 5 melhores decks | 325 / 375 / 425 | Nesta spec |
| Torneios | `tournament` | Pontos em torneios | 10 / 50 / 200 | Spec 10 |
| GAS | `gas` | Soma do GAS dos decks | A definir | Em breve |
| Trocas | `trades` | Trocas confirmadas | 1 / 10 / 50 | Em breve |
| Vendas | `sales` | Vendas confirmadas | 1 / 10 / 50 | Em breve |

- Top 5 SAS: os marcos equivalem a médias de 65, 75 e 85 por deck (75 é onde começa o selo dourado do SAS no app). Com menos de 5 decks, soma os que houver.
- O estágio é **calculado a partir dos decks** quando o perfil abre, sem campo gravado. Assim não há valor para o usuário adulterar. Se ele perder decks, o estágio pode cair.

### Badge em exposição

- Ocupa o lugar do contador "Correntes", ao lado do número de decks: ícone, nome e estágio. Aparece também na lista de contas da busca.
- O dono escolhe em `/badges`, no botão **Expor no meu perfil**. Só vale badge a partir do 1º marco; nas acorrentadas, o botão fica desabilitado.
- Grava-se só **qual** badge foi escolhida, nunca o estágio. O ícone mostrado é sempre o do estágio atual.
- Sem escolha, ou se a badge escolhida voltar a ficar acorrentada, mostra a de maior estágio (empate: ordem da tabela acima).
- Sem nenhuma badge alcançada: o visitante vê só o número de decks, centralizado; o dono vê o espaço tracejado com "Alcance um marco para expor uma badge", que leva a `/badges`.

### Ícones

24 SVGs em `assets/icons/badges/<badge>_<estágio>.svg`, gerados por `tool/gen_badge_icons.py`, no mesmo traço dos ícones da spec 02 (contorno `#1B1020`, sombra chapada). A moldura é um hexágono facetado, para não confundir com os medalhões de estatística. A silhueta também muda a cada estágio (correntes, moldura lisa, um cristal, coroa de cristais), então a leitura não depende só da cor. Usar a partir de 36 px.

## Mudanças

### 1. Dados

Coleção nova `profiles/{uid}`:

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | `displayName`, até 100 caracteres |
| `name_search` | lista de string | Prefixos, em minúsculas e sem acento, de cada palavra e do nome completo (até 20 caracteres cada) |
| `thumb` | string | Foto recortada em 128×128 px (PNG) em base64, até 90.000 caracteres; `''` sem foto |
| `featured_badge` | string | `decks` \| `sas` \| `tournament` \| `gas` \| `trades` \| `sales` \| `''` (sem escolha) |
| `deck_count`, `sas_top5` | número | Só para a lista da busca (quantidade e estágio da badge). O perfil recalcula pelos decks |
| `updated_at` | timestamp | `serverTimestamp()` |

- O ID é o `uid`, e **o e-mail não entra no documento**.
- `decks` ganha `owner_uid` (`''` em deck abandonado), gravado junto com `owner_name` em todos os pontos que gravam ou liberam um deck, e preenchido por `syncOwnerName` nos decks antigos.
- O perfil é criado ou atualizado no cadastro, ao abrir `/user` e ao trocar nome ou foto. A exclusão da conta apaga o perfil.
- **Contas antigas só aparecem na busca depois que o dono abrir a versão nova.** Até lá, o nome na página do deck não é clicável.

### 2. Regras (`firestore.rules`)

- `profiles/{uid}`: leitura para autenticados; criação, atualização e exclusão só com `request.auth.uid == uid`, com campos restritos à tabela acima, `featured_badge` na lista de valores e limites de tamanho em `name`, `name_search` e `thumb`.
- `decks`: `owner_uid`, quando alterado, precisa ser o `uid` de quem grava, ou `''` ao abandonar. O campo é opcional, para não quebrar versões antigas do app.

### 3. Telas

- **`/player`** (recebe `{"uid": ...}`, sem navbar, com voltar): avatar, nome, número de decks, badge em exposição (tocar abre `/badges`) e decks com ordenação e busca. Sem editar, escanear ou sincronizar. Decks por `where owner_uid == uid`. Se o `uid` for o do próprio usuário, abre `/user`.
- **`/search`**: campo com foco automático, seletor Contas/Decks, estados inicial e sem resultado. Trocar o seletor mantém o texto. Debounce de 500 ms, como hoje.
  - Contas: `where name_search arrayContains <termo>`, `limit(20)`.
  - Decks: mesma busca atual por trecho do nome, com a coleção carregada uma única vez por abertura da tela. O débito 4 continua.
- **`/badges`**: seletor das 6 badges, ícone grande, progresso e os 4 estágios. No próprio perfil, inclui o botão **Expor no meu perfil** / **Em exposição no seu perfil**.
- **Página do deck**: o nome do dono vira um botão com avatar de iniciais e seta. Sem `owner_uid`, continua como texto.
- **`/home`**: a lupa abre `/search`, e saem o diálogo e o chip de busca dessa tela. `/user` continua com o diálogo.
- **`/user`**: a badge em exposição substitui o contador de correntes (tocar abre `/badges`). O perfil não tem painel com todas as badges: elas ficam só em `/badges`.
- `CardWidget` usa `pushReplacementNamed` para abrir `/deck`. Trocar por `pushNamed`, senão o voltar não retorna ao perfil nem à busca.

### 4. Componentes

`BadgeIcon`, `FeaturedBadge` e `lib/utils/badges.dart` (enum das badges, marcos e cálculo do estágio). O cabeçalho do perfil sai de `user.dart` para um componente usado também em `/player`. Declarar `assets/icons/badges/` no `pubspec.yaml`.

### 5. Traduções

Seções novas `BADGES`, `SEARCH` e `PLAYER` nos três idiomas. Remover `USER.CHAINS`, que fica sem uso.

### 6. Contexto

Atualizar as seções 2 (Chains), 4 (rotas e componentes), 5 (`profiles`, `owner_uid` e regras), 7, 9 e 10 (Challonge) da spec 00.

### 7. Detalhes técnicos

**Perfil (`_firebase_collections.dart`)**
- `syncProfile({String? name, docs})`: monta o documento (nome, `name_search`, `thumb`, `deck_count`, `sas_top5`), compara com o atual e só grava se algo mudou, com `set(merge: true)`. `featured_badge: ''` só na criação. Sem `docs`, busca os decks no servidor.
- Chamadas: `register`, `completeProfile`, `updateUser` (nome), `uploadUserImage`, abertura de `/user` e fim da sincronização com a DoK em `/user` e `/edituser`. Falhar aqui nunca interrompe o fluxo principal.
- `/user` usa `snapshots(includeMetadataChanges: true)` e só dispara `syncOwnerName` e `syncProfile` quando `metadata.isFromCache == false`: um snapshot parcial do cache gravaria números errados.
- `deleteUser`: apaga `profiles/{uid}` **antes** de liberar os decks e apagar a conta.

**Posse (`owner_uid`)**
- Gravar em `insertDeck` e na reivindicação de `saveDeck`; `''` em `unlinkDecksUser`.
- `syncOwnerName` passa a corrigir `owner_name` e `owner_uid`, em lotes de até 400 gravações.
- Versões antigas do app não conhecem o campo: podem apagá-lo (`set`) ou deixá-lo desatualizado ao abandonar ou reivindicar. `/player` ignora decks com `user_email == ''`, e a página do deck só usa `owner_uid` se `user_email` não estiver vazio. O valor se corrige quando o dono abre `/user`.

**Busca**
- Normalização única (minúsculas, sem acento, espaços colapsados) para gravar `name_search` e para o termo. O termo é cortado em 20 caracteres na consulta e o resultado é conferido no cliente com o termo completo.
- Resposta atrasada de um termo anterior é descartada.
- A coleção `decks` só é carregada na primeira busca por deck com termo preenchido.

**Navegação**
- `/badges` recebe `{uid, name, deckCount, sasTop5, featured}` já calculados, sem reler os decks. No próprio perfil, a escolha é lida e gravada em `profiles/{uid}`, e `/user` acompanha o documento por stream.
- `openPlayer(context, uid)` centraliza a regra: o próprio `uid` abre `/user`; os demais, `/player`.
- Com `CardWidget` em `pushNamed`, a navbar de `/deck` passa a usar `pushNamedAndRemoveUntil`, para a pilha não crescer.

**Publicação:** as regras do Firestore precisam ser publicadas **antes** da versão nova do app (`firebase deploy --only firestore:rules`). Sem elas, o perfil não é criado e a exclusão de conta falha.

## Decisões (2026-12-14)

1. Torneios com implementação própria, sem a API do Challonge.
2. A badge de SAS soma os 5 melhores decks.
3. Marcos de Decks: 10 / 50 / 150.
4. Todos os perfis são visíveis para qualquer usuário logado; não há perfil privado.
5. O contador "Correntes" é aposentado e dá lugar à badge em exposição.

## Como testar

1. Na página de um deck de outra pessoa, tocar no nome do dono abre o perfil; voltar retorna ao deck.
2. Deck próprio: o nome abre `/user`. Deck abandonado ou sem `owner_uid`: nome não clicável.
3. Lupa → Contas: "mar" encontra "Mário" e "Marina". Trocar para Decks mantém o termo.
4. Busca vazia e sem resultado mostram as mensagens certas.
5. Contas com 9, 10, 49, 50, 149 e 150 decks ficam no estágio esperado.
6. Top 5 SAS: com 6 ou mais decks, só os 5 maiores contam; somas de 324, 325, 375 e 425 dão os estágios esperados.
7. Expor uma badge alcançada reflete no perfil público e na busca. Acorrentada não pode ser exposta. Sem escolha, aparece a de maior estágio.
8. Conta sem badge alcançada: o visitante não vê o espaço da exposição; o dono vê o convite.
9. Trocar nome ou foto reflete no perfil público. Excluir a conta remove o perfil da busca.
10. Regras: gravar em `profiles` de outro `uid` é negado; `users` de outra pessoa continua ilegível.
11. `flutter analyze` e `flutter test` sem erros.
