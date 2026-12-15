# 10 · Torneios (suíço, melhor de 1)

Status: **implementado** (2026-12-15); regras do Firestore publicadas em produção; testado em aparelho com uma conta (ver "Testes no aparelho")
Branch: `feat/tournaments`
Protótipo: [ForgeBase — Torneios](https://claude.ai/artifact/5D9RbrpicM1rXpto2VqSmz)
Depende de: spec 09 (perfis públicos e badges)

## Objetivo

1. Qualquer usuário cria um torneio suíço em melhor de 1. Os jogadores entram por código ou são adicionados pelo organizador, que também cadastra jogadores **sem conta**.
2. Os jogadores acompanham as mesas e a classificação ao vivo e reportam as próprias partidas (vencedor + chaves de cada um, de 0 a 3). O oponente confirma.
3. No fim, o top 3 recebe pontos, que alimentam a badge **Torneios** (até aqui ela aparecia como "Em breve").
4. Opções do organizador: **torneio selado** (decks abertos no início, ninguém registra deck) e **taxa de inscrição** com chave Pix, só informativa.

## Regras do torneio

### Partida
- Melhor de 1: toda partida tem vencedor, sem empate.
- O resultado traz o vencedor e as chaves forjadas por cada um (0 a 3). O vencedor nunca tem menos chaves que o perdedor. Se o jogo vai ao tempo, as chaves podem empatar (ex.: 2 × 2), e vale o vencedor do desempate do próprio jogo (regras oficiais, TRG 2.3: chaves, Æmber, correntes, criaturas, primeiro jogador).
- Um jogador reporta e o oponente confirma ou contesta. Quem reportou pode corrigir enquanto o oponente não responde.
- Mesa com jogador sem conta: o jogador com conta reporta e o organizador confirma, ou o organizador reporta direto.
- O organizador decide mesas contestadas e pode gravar ou corrigir qualquer mesa da rodada atual.

### Emparelhamento
- Rodada 1 aleatória.
- Depois, ordem da classificação (desempates abaixo), de cima para baixo, sem repetir oponente. Se não houver emparelhamento sem revanche, aceita a revanche que fica mais embaixo na tabela.
- Número ímpar de jogadores ativos: o pior colocado que ainda não teve bye recebe o bye (vitória, 0 × 0 chaves).
- Quem desiste sai das próximas rodadas, mas continua na tabela e conta no SoS dos oponentes.

### Classificação e desempate
1. **Vitórias** (bye conta).
2. **SoS**: soma das vitórias dos oponentes enfrentados (bye não conta como oponente).
3. **SoS estendida (SoSE)**: soma do SoS dos oponentes.
4. **Saldo de chaves**: forjadas − sofridas (bye não soma).
5. **Confronto direto**, entre dois empatados que se enfrentaram.
6. **Ordem de inscrição** (`joined_at`).

Só mesas `confirmed` entram na conta.

### Rodadas sugeridas

| Jogadores | Rodadas |
|---|---|
| 2 | 1 |
| 3–4 | 2 |
| 5–8 | 3 |
| 9–16 | 4 |
| 17–32 | 5 |
| 33+ | 6 |

O organizador escolhe de 1 a 9 rodadas e pode mudar até iniciar. A sugestão é ⌈log₂ n⌉ (mínimo 1, máximo 6).

### Pontos do top 3

| Jogadores **com conta** inscritos | 1º | 2º | 3º |
|---|---|---|---|
| menos de 4 | — | — | — |
| 4–7 | 6 | 4 | 2 |
| 8–15 | 12 | 8 | 4 |
| 16+ | 18 | 12 | 6 |

- Exige ao menos 4 jogadores com conta e 3 rodadas jogadas. Abaixo disso, o torneio vale, mas sem pontos.
- Jogador sem conta no top 3 não recebe, e os pontos dele não passam para o 4º.
- Badge Torneios: soma dos pontos, marcos 10 / 50 / 200.

### Selado e taxa
- **Selado**: a inscrição não pede deck, e as mesas e a tabela não mostram deck.
- **Taxa**: valor em reais e chave Pix, visíveis para todos os inscritos e para quem abre o torneio pelo código. Não bloqueia a entrada; o app não cobra nem confere pagamento.
- As duas opções, o nome, a data e as rodadas podem ser alterados enquanto o torneio está com inscrições abertas.

## Dados (Firestore)

### `tournaments/{code}`

O ID do documento é o próprio código de entrada: 5 caracteres do alfabeto `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` (sem I, O, 0 e 1). Ele é gerado no cliente e criado em transação; se o código já existir, gera outro.

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | 3–60 caracteres |
| `date` | timestamp \| null | Data e hora, opcional |
| `owner_uid`, `owner_name` | string | Organizador |
| `status` | string | `open` → `running` → `finished`, sem volta |
| `rounds` | int | 1–9 |
| `current_round` | int | 0 enquanto `open` |
| `sealed` | bool | Torneio selado |
| `fee` | number \| null | Taxa em reais (0 < fee ≤ 10.000), ou null |
| `pix_key` | string | Até 140 caracteres, `''` sem taxa |
| `player_uids` | list | `uid` dos inscritos **com conta** (para "meus torneios") |
| `awards` | map | `{uid: pontos}` do top 3, gravado ao encerrar |
| `awarded_uids` | list | Chaves de `awards`, para consulta por `array-contains` |
| `created_at`, `updated_at` | timestamp | `serverTimestamp()` |

### `tournaments/{code}/players/{pid}`

`pid` = `uid` para quem tem conta; `g_<aleatório>` para jogador sem conta.

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | Até 100 caracteres |
| `uid` | string | `''` sem conta |
| `deck_id`, `deck_name`, `deck_expansion` | string | `''` sem deck |
| `deck_sas` | number | 0 sem deck |
| `dropped` | bool | Desistiu |
| `joined_at` | timestamp | Ordem de inscrição (último desempate) |

### `tournaments/{code}/matches/{mid}`

`mid` = `r{rodada}t{mesa}` (ex.: `r2t3`).

| Campo | Tipo | Descrição |
|---|---|---|
| `round`, `table` | int | |
| `a`, `b` | string | `pid` dos jogadores; `b == ''` é bye |
| `a_uid`, `b_uid` | string | `uid` dos jogadores (`''` sem conta), usados pelas regras |
| `status` | string | `pending`, `reported`, `confirmed`, `disputed` |
| `winner` | string | `a`, `b` ou `''` |
| `keys_a`, `keys_b` | int | 0–3 |
| `reported_by` | string | `uid` de quem reportou, `''` antes do reporte |

Bye: `b = ''`, `status = confirmed`, `winner = a`, `keys_a = keys_b = 0`.

### Perfil
- `profiles/{uid}` ganha `tournament_points` (número, **opcional** nas regras, para não quebrar versões antigas). `syncProfile` grava a soma de `awards[uid]` dos torneios com `awarded_uids array-contains uid`.
- `/user` e `/player` calculam os pontos com a mesma consulta; a busca de contas usa o campo do perfil.

### Consultas e índices
- Meus torneios: `where player_uids array-contains uid` **e** `where owner_uid == uid` (o organizador pode não jogar), juntas e ordenadas no cliente por `date`/`created_at`. Sem `orderBy` no servidor, então **sem índice composto novo**.
- Pontos: `where awarded_uids array-contains uid`.

## Regras (`firestore.rules`)

Funções `tournament(code)` (via `get`) e validação de campos com `hasOnly`/`hasAll` e limites de tipo e tamanho.

- `tournaments/{code}`
  - Leitura: autenticado.
  - Criação: `owner_uid == auth.uid`, `status == 'open'`, `current_round == 0`, `player_uids` vazio ou `[auth.uid]`, `awards` vazio, campos válidos.
  - Atualização pelo organizador: `owner_uid`, `created_at` e `code` imutáveis; transições de status só `open→running→finished`; `rounds`, `sealed`, `fee`, `pix_key`, `name`, `date` só mudam com `status == 'open'`; `awards`/`awarded_uids` só na transição `running→finished`, com até 3 entradas, valores em `[2, 4, 6, 8, 12, 18]` e chaves contidas em `player_uids`; imutáveis depois.
  - Atualização por outro usuário: só `player_uids` (e `updated_at`), adicionando ou removendo **o próprio** `uid`, com `status == 'open'`.
  - Exclusão: organizador, com `status != 'finished'` (o cliente apaga as subcoleções antes).
- `players/{pid}`
  - Leitura: autenticado.
  - Criação com o torneio `open`: pelo organizador (qualquer `pid`; com conta, `pid == uid`; sem conta, `pid` começa com `g_` e `uid == ''`), ou pelo próprio jogador (`pid == uid == auth.uid`). Em torneio selado, os campos de deck ficam vazios.
  - Atualização: organizador, com o torneio não encerrado; o próprio jogador só os campos de deck (torneio `open` e não selado) ou `dropped: false → true` (torneio `running`).
  - Exclusão: organizador ou o próprio jogador, com o torneio `open`.
- `matches/{mid}`
  - Leitura: autenticado.
  - Criação e exclusão: organizador.
  - Atualização pelo organizador: qualquer campo de resultado, com o torneio `running`.
  - Atualização por participante (`auth.uid in [a_uid, b_uid]`, torneio `running`, `round == current_round`):
    - **reportar**: altera só `winner`, `keys_a`, `keys_b`, `status`, `reported_by`; `status → reported`, `reported_by == auth.uid`; permitido com `pending`, ou com `reported` se ele mesmo reportou; resultado válido (vencedor em `a`/`b`, chaves 0–3, vencedor ≥ perdedor).
    - **confirmar/contestar**: altera só `status`, de `reported` para `confirmed` ou `disputed`, e `reported_by != auth.uid`.
- `profiles`: `tournament_points` entra em `hasOnly` (não em `hasAll`), número ≥ 0.

**Publicação:** as regras precisam ser publicadas antes da versão nova do app.

## Telas

Navegação: a barra ganha a aba **Torneios** entre Início e Perfil (`home, tournaments, user, settings`). O enum `_SelectedTab`, hoje duplicado em 5 páginas, vira um enum único em `crystal_nav_bar.dart`.

| Rota | Tela | Notas |
|---|---|---|
| `/tournaments` | Lista | Botões "Criar torneio" e "Entrar com código"; seções Em andamento, Inscrições abertas, Encerrados; card da rodada atual com atalho para a própria mesa |
| `/tournament/create` | Criar e editar | Recebe `{"code"}` para editar. Nome, data (date + time picker), rodadas (stepper), **"Vou jogar neste torneio"** (ligado por padrão), selado, taxa (valor + chave Pix) |
| `/tournament/join` | Entrar com código | Campo de 5 caracteres (maiúsculas), card do torneio, card da taxa com "Copiar" a chave, aviso de selado, **campo de deck com "Trocar"** que abre o seletor com busca |
| `/tournament` | Torneio | Recebe `{"code"}`. Uma tela por estado (abaixo) |
| `/tournament/add-player` | Adicionar jogador | Abas **Com conta** (busca de `profiles`) e **Sem conta** (nome) |

`/tournament` por estado:
- **open**: código com "Copiar código", stepper de rodadas e sugestão (organizador), card da taxa, card "Vale pontos" (ou o motivo de não valer), inscritos com deck e marca "sem conta", remover (organizador), "Editar", "Iniciar torneio" (organizador, mínimo 2 jogadores), "Sair do torneio" (jogador) e "Escolher/Trocar deck" (jogador, não selado). Organizador também pode **cancelar** o torneio.
- **running**: abas **Rodada | Classificação**.
  - Jogador: card da própria mesa (deck do oponente, se houver) com "Reportar resultado" (folha com vencedor + chaves 0–3, validação e aviso de "foi ao tempo"), estado "aguarda confirmação" com "Corrigir", ou "Confirmar / Contestar" quando o oponente reportou. Outras mesas com status. "Desistir do torneio".
  - Organizador: progresso "x de y mesas confirmadas", ação em cada mesa ("Decidir", "Reportar", "Confirmar"), e "Fechar rodada e emparelhar a próxima" ou, na última, "Encerrar torneio e mostrar resultado", liberados quando todas as mesas estão `confirmed`.
  - Classificação: colunas V–D, SoS, SoSE, ±CH e a legenda dos desempates.
- **finished**: pódio do top 3 com pontos, card da badge Torneios do usuário (se pontuou), explicação dos pontos e a tabela final.

Componentes novos: `DeckPickerSheet` (folha com busca por nome, ordenada por SAS, "Entrar sem deck"), `MatchCard`, `ReportSheet`, `StandingsTable`, `FeeCard`.

O status das mesas usa texto e cor juntos: Jogando, Aguarda confirmação, Confirmado, Contestado, Organizador reporta.

## Código

- `lib/utils/swiss.dart` (sem Firebase, testável): modelos `SwissPlayer` e `SwissMatch`, `computeStandings`, `pairNextRound` (com `Random` injetável), `suggestedRounds`, `tournamentAwards`, `validResult`.
- `lib/utils/tournaments.dart`: acesso ao Firestore (criar com código único, entrar, sair, adicionar e remover jogadores, iniciar, reportar, confirmar, contestar, decidir, fechar rodada, encerrar com `awards`, cancelar, streams do torneio, jogadores e mesas, meus torneios, pontos de um `uid`).
- `lib/utils/badges.dart`: `ForgeBadge.tournament` ativa; `BadgeStats` ganha `tournamentPoints` (opcional, padrão 0).
- `/user`, `/player`, `/badges`, `openBadges` e a busca de contas passam a considerar os pontos.
- Iniciar torneio: grava `status: running`, `current_round: 1` e as mesas da rodada 1 em um único `WriteBatch`. Fechar rodada: mesas da próxima rodada + `current_round` no mesmo lote. Encerrar: `status: finished` + `awards` + `awarded_uids`.
- Clipboard (`Clipboard.setData`) para o código e a chave Pix; nenhum pacote novo.
- Traduções: seção nova `TOURNAMENT` e `NAV.TOURNAMENTS`, nos três idiomas.

## Fora do escopo

- Top cut, eliminação simples, 2LO e partidas melhor de 3.
- Cronômetro de rodada.
- Notificações push.
- Confirmação de pagamento da taxa.
- Lista pública de torneios.

## Como testar

1. Criar torneio com e sem taxa, com e sem selado, e editar antes de iniciar. Mudar as rodadas.
2. Entrar por código com outra conta, escolher e trocar o deck pela busca; em torneio selado, a escolha não aparece. Código inválido mostra erro.
3. Organizador adiciona conta pela busca e jogador sem conta pelo nome; a marca "sem conta" aparece em inscritos, mesas e tabela.
4. Iniciar com número ímpar: um bye por rodada, nunca repetido para o mesmo jogador.
5. Reportar 3 × 1 e 2 × 2 (ao tempo); 1 × 2 com vencedor de 1 chave é bloqueado. Oponente confirma; contestar leva ao organizador.
6. Mesa com jogador sem conta: organizador reporta ou confirma.
7. "Fechar rodada" só libera com todas as mesas confirmadas; as rodadas 2+ não repetem oponentes.
8. Classificação: desempates na ordem da regra (testes unitários cobrem o exemplo do protótipo: Bruna, Marina e Marcos com 2 vitórias, SoS 6, 5 e 3).
9. Encerrar: pódio, pontos conforme a tabela, badge Torneios atualizada no perfil e na busca. Torneio com 3 contas ou 2 rodadas não dá pontos.
10. Regras: jogador não reporta mesa alheia, não confirma o próprio reporte, não altera `awards`; quem não é organizador não inicia nem fecha rodada.
11. `flutter analyze` sem novos avisos; `flutter test` com os testes de `swiss.dart`.

## Testes no aparelho

Feito em 2026-12-15 (Android, app em inglês, Firestore de produção), com o torneio "Teste Claude" (código `ZZH3S`, encerrado):

- [x] Lista vazia, criar com taxa e Pix, cartão da taxa e aviso de pontos.
- [x] Adicionar 2 jogadores sem conta; marca "no account" em inscritos, mesas e tabela.
- [x] Seletor de deck com busca ("lins" → 1 de 31) e troca de deck.
- [x] 3 jogadores e 3 rodadas: bye rotaciona, sem revanche; organizador reporta mesas com convidado (confirmação direta).
- [x] Reporte 3 × 0, 3 × 2 e 2 × 2 (nota de "tempo"); fechar rodadas; encerrar; pódio e "sem pontos" (< 4 contas).
- [x] Classificação: empate em V–D, SoS e SoSE decidido pelo saldo de chaves.
- [x] Lista com "em andamento" (atalho "Report result") e "encerrado".

Corrigido durante o teste: `setState` que devolvia Future na lista; folhas de reporte e de deck atrás da barra do Android; ícone invisível e quebra de linha nos botões; cabeçalhos da tabela e ordinais do pódio sem tradução; nota de "fechar rodada" aparecendo com o botão já liberado.

Segunda sessão (2026-12-15), torneios "TesteSelado2" (`JKUVL`, encerrado) e dois cancelados:

- [x] Código inexistente ("not found") e código de torneio encerrado ("inscrições encerradas").
- [x] Torneio selado: sem escolha de deck. Editar nome, rodadas e taxa (R$ 5,50 sem Pix) antes de iniciar; mudar rodadas na tela do torneio.
- [x] Busca de jogador com conta (quem já está aparece como "já inscrito"); remover convidado.
- [x] "Correct" depois de confirmado, com o novo resultado refletido na mesa e na tabela.
- [x] Organizador sai (drop) no meio: a mesa atual continua, as rodadas seguintes não o incluem e ele aparece riscado na tabela.
- [x] Organizador sai da lista de jogadores e volta pelo código, escolhendo o deck pela busca; cancelar torneio.
- [x] App em pt-BR.

Corrigido na segunda sessão: sombra roxa atrás do botão "Cancelar torneio"; organizador que saía da lista de jogadores era levado de volta à lista de torneios; a lista de torneios não atualizava ao voltar de um torneio aberto por "Criar" ou "Entrar" (agora as duas telas devolvem o código e a lista abre o torneio).

Ajustes pedidos depois dos testes: botões da lista viraram "Criar" e "Entrar" com ícone; fotos de perfil no pódio e na lista de inscritos (lidas de `profiles/{uid}.thumb`); confirmação antes de remover jogador; botão "Entrar como jogador" para o organizador fora da lista; botões de perigo sem a sombra deslocada.

Pendentes (precisam de outra conta ou de mais contas):

- [ ] Entrar por código com outra conta.
- [ ] Oponente com conta confirma; contestar e organizador decidir.
- [ ] Torneio com 4+ contas e 3+ rodadas: pontos no pódio, `tournament_points` no perfil e badge Torneios.
