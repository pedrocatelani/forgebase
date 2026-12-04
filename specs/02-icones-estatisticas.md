# 02 · Ícones de estatística do deck

Status: **aprovado** (ícones v0.2, cartunesco; card A4). Implementação em [03-redesign-card-deck-sobre.md](03-redesign-card-deck-sobre.md)
Protótipos e catálogo: canvas "ForgeBase · Protótipos de front-end" (https://claude.ai/artifact/DXF1SeKsx1NEPbQuHkWxPd)

## Decisões

- **Página de estatísticas do deck:** protótipo C (resumo do SAS em forma de conta, radar com 6 traits, divisão por casa e lista completa).
- **Sobre nós:** protótipo C (manifesto em capítulos).
- **Card de deck:** A4, que junta o A2 e o A3: faixa superior do A2 (casas sobrepostas e expansão), miolo do A3 (selo do SAS sombreado e mini card "Top x%") e rodapé do A2 (6 medalhões com os valores).
- **Ícones:** v0.2, cartunesca, aprovada. A v0.1 (metálica, com gradientes) foi descartada por parecer moderna demais.

## Objetivo

Trocar os `Icons.*` do Material usados nas estatísticas (`CardWidget`, `DeckPage`) por um conjunto próprio, inspirado na linguagem visual do KeyForge, e padronizar cor e categoria de cada trait.

Hoje há ícones repetidos para conceitos diferentes (`Icons.diamond` para Æmber esperado e controle; `Icons.wifi_protected_setup` para recursão e "outros"), e as cores variam entre o card e a página do deck.

## Linguagem visual

- **Medalhão**, como os ícones de casa (`assets/houses/*.png`): aro com a cor da categoria e disco escuro.
- **Traço de ilustração (v0.2):** contorno de tinta grosso (`#1B1020`), sombra chapada (cel shading, sem gradientes), brilho branco no canto superior esquerdo, faíscas e formas levemente irregulares, como se fossem desenhadas à mão. O aro tem pontos gravados.
- **Materiais:** ouro, prata, Æmber, madeira e pergaminho, com gemas na cor da categoria.
- **Versão chapada** (uma cor, sem aro) para tamanhos menores que 24 px e para linhas densas.
- Os desenhos são originais: inspirados no estilo do jogo, sem copiar artes oficiais.

| Tamanho | Versão |
|---|---|
| ≥ 28 px | Medalhão |
| < 24 px | Chapada |

## Categorias e cores

| Categoria | Aro (claro → escuro) | Traits |
|---|---|---|
| Æmber | `#FFC23D` → `#B5740E` | `expectedAember`, `aemberControl`, `bonusAember` |
| Criatura | `#F0603A` → `#9A2414` | `creatureControl`, `effectivePower`, `creatureProtection` |
| Velocidade | `#4FB0F0` → `#1B5FA3` | `efficiency`, `disruption`, `recursion` |
| Extras | `#7BD66A` → `#2F7A32` | `other` |
| Contagem de cartas | `#D76BE8` → `#7A1F92` | `creatureCount`, `actionCount`, `artifactCount`, `upgradeCount` |
| Nota do deck | `#B692F6` → `#5A3BA8` | `sas`, `aerc`, `synergy`, `antiSynergy`, `sasPercentile` |

## Mapeamento

| Campo | Arquivo | Símbolo |
|---|---|---|
| `expectedAember` | `aember_expected.svg` | Fragmento de Æmber lapidado |
| `aemberControl` | `aember_control.svg` | Fragmento partido ao meio |
| `bonusAember` | `aember_bonus.svg` | Fragmento + moeda "+" |
| `creatureControl` | `creature_control.svg` | Três marcas de garra |
| `effectivePower` | `effective_power.svg` | Espada |
| `creatureProtection` | `creature_protection.svg` | Escudo com gema azul |
| `efficiency` | `efficiency.svg` | Leque de cartas com raio |
| `disruption` | `disruption.svg` | Chave partida com faísca |
| `recursion` | `recursion.svg` | Carta dentro de seta circular |
| `other` | `other.svg` | Estrela rúnica |
| `creatureCount` | `creature_count.svg` | Elmo com pluma |
| `actionCount` | `action_count.svg` | Pergaminho |
| `artifactCount` | `artifact_count.svg` | Orbe no pedestal |
| `upgradeCount` | `upgrade_count.svg` | Divisas de patente |
| `sas` | `sas.svg` | Chave com Æmber |
| `aerc` | `aerc.svg` | Balança |
| `synergy` | `synergy.svg` | Anéis entrelaçados |
| `antiSynergy` | `anti_synergy.svg` | Anel partido |
| `sasPercentile` | `percentile.svg` | Troféu com estrela |

## Implementação

1. Adicionar `flutter_svg` ao `pubspec.yaml` (funciona em Android e Windows).
2. Colocar os SVGs em `assets/icons/stats/medal/` e `assets/icons/stats/flat/` e declarar as pastas em `flutter.assets`.
3. Criar `lib/components/stat_icon.dart`:
   - `enum StatTrait` com um valor por campo da tabela acima (nome igual ao campo do Firestore), cada um com arquivo, categoria e rótulo (chave de tradução).
   - `StatIcon(trait, size)` escolhe medalhão ou chapado pelo tamanho.
   - `StatCategory` com a cor de cada categoria, para seções, barras e textos.
4. Substituir os `Icon(...)` de `card.dart`, `deck.dart` e `infocard.dart` (o `InfoCard` passa a receber `Widget icon` ou `StatTrait`).
5. Trocar as cores fixas de `CardGradient` pelas de `StatCategory`.
6. Atualizar o `00-project-context.md` (componentes e assets).

Os SVGs de rascunho são gerados por script; ao implementar, versionar o script em `tool/` para facilitar ajustes.

## Decisões em aberto

Nenhuma. A fonte Cinzel (via `google_fonts`) e a tradução do Sobre foram decididas na spec 03.

## Critérios de aceite

- Nenhum `Icons.*` do Material nas estatísticas de `CardWidget` e `DeckPage`.
- Cada trait usa o mesmo ícone e a mesma cor no card e na página do deck.
- Ícones nítidos de 16 a 64 px, no Android e no Windows.
