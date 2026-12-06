# 07 · Login com Google, paginação da Home e nova splash

Status: **implementado e validado pelo dev**
Branch: `feat/google-login-pagination-splash`
Trello:
- [Arrumar integração com Google](https://trello.com/c/HI1pfg9M/19-arrumar-integra%C3%A7%C3%A3o-com-google)
- [Ajustar paginação](https://trello.com/c/KI1W8xwx/20-ajustar-pagina%C3%A7%C3%A3o)

Protótipo da splash: [ForgeBase — Protótipos de Splash Screen](https://claude.ai/artifact/UpfPqUUkvV8gk5CSfan3AY)

## Objetivo

1. Fazer o login e o cadastro com a conta Google funcionarem.
2. Fazer a lista da Home liberar os decks que saíram da tela, para cima e para baixo, sem travar em listas longas.
3. Trocar a splash screen, que hoje aparece cortada no Android 12+.

## 1. Login com Google

### Diagnóstico

O login com Google nunca foi implementado:
- Em `login.dart`, o ícone do Google tem `onTap: () {}`.
- Não há o pacote `google_sign_in` no `pubspec.yaml`.
- No `google-services.json`, `oauth_client` está vazio nos dois apps Android (`com.example.forgebase` e `forgebase.app`). Isso indica que não há SHA-1 cadastrado no Firebase. Sem SHA-1, o Google Sign-In falha no Android mesmo com o código pronto.

### Configuração (feita pelo dev, no console)

1. Firebase Console › Authentication › Sign-in method: ativar o provedor **Google**.
2. Configurações do projeto › app `com.example.forgebase` (o `applicationId` atual): adicionar o **SHA-1 e o SHA-256** do keystore de debug (`cd android && ./gradlew signingReport`). Quando houver um keystore de release, adicionar o dele também.
3. Baixar o `google-services.json` novo, que passa a ter `oauth_client`, e substituir o de `android/app/`.

### Fluxo

1. Na tela de login, o botão "Entrar com Google" (com o ícone e o texto, e não só o ícone) chama `AuthService.signInWithGoogle(context)`.
2. A seleção de conta usa o `google_sign_in` e o login no Firebase usa `GoogleAuthProvider.credential(idToken)` com `signInWithCredential`. Se o usuário cancelar, nada acontece e nenhum aviso aparece.
3. Se `users/{email}` já existir, o app aplica o idioma salvo e vai para `/home`, como no login por e-mail.
4. Se não existir (primeiro acesso), o app vai para a tela nova **Completar cadastro** (`/complete-profile`). Ela pede a chave da API do DoK (validada como no cadastro) e o idioma. O nome vem do Google e pode ser editado. Ao confirmar, o app cria `users/{email}` com os mesmos campos do cadastro (`user`, `api_key`, `user_image: ''`, `language`), e as regras atuais já aceitam esse documento.
5. Se o usuário fechar o app no meio do cadastro: na abertura, `initialRoute` hoje só verifica `currentUser`. Passa a verificar também se `users/{email}` existe; se não existir, abre `/complete-profile`. A tela também tem a opção "Sair".
6. Os textos novos ficam na seção `AUTH`, nos três idiomas.

### Contas que só têm Google (sem senha)

- **Excluir conta** (`AuthService.deleteUser`): hoje reautentica com `EmailAuthProvider` e senha. Passa a verificar `currentUser.providerData`: se a conta for do Google, reautentica com o Google e não pede senha.
- **Trocar senha** (em `edituser`): só aparece se a conta tiver o provedor `password`.
- O cadastro por e-mail e senha continua igual.

### Riscos

- **Mesmo e-mail nos dois provedores**: o Firebase usa "uma conta por e-mail". Se alguém cadastrou um @gmail.com com senha e entra com o Google, o Firebase confia no Google e pode trocar o provedor de senha pelo do Google, se o e-mail não estava verificado. O documento `users/{email}` e os decks continuam os mesmos, porque usamos o e-mail como chave. Só o login por senha deixa de funcionar. Vamos documentar e testar esse caso.
- **Facebook**: o card o cita como extra opcional. **Decisão: fora desta spec**, que trata só do Google. Exige criar um app na Meta, a revisão deles, uma política de privacidade publicada e o hash da chave. Pode virar um card próprio.

## 2. Paginação da Home

### Diagnóstico

- `documents` só cresce: cada página de 20 é somada à lista e nunca sai. O `ListView.builder` descarta os widgets fora da tela, mas os dados de todos os decks carregados (casas, cartas, estatísticas) ficam na memória.
- A próxima página só é pedida quando `pixels == maxScrollExtent` exatamente. Com rolagem rápida, isso às vezes não dispara, ou dispara tarde.
- Fora do card, mas pelo mesmo motivo: a **busca** baixa a coleção `decks` inteira, sem `limit`, e filtra o nome no aparelho (`home.dart`, `isSearching`). Fica anotado como débito; não muda nesta spec.

### Solução: janela deslizante de 3 páginas

- A lista guarda **no máximo 60 decks** (3 páginas de 20), com dois cursores: `firstDoc` e `lastDoc`, e duas flags: `hasMoreAbove` e `hasMoreBelow`.
- **Para baixo**: a ~600 px do fim, o app carrega `startAfterDocument(lastDoc).limit(20)`. Se a janela passar de 60, saem os 20 primeiros e `hasMoreAbove` fica `true`.
- **Para cima**: a ~600 px do topo, com `hasMoreAbove`, o app carrega `endBeforeDocument(firstDoc).limitToLast(20)` na mesma ordenação. Se passar de 60, saem os 20 últimos e `hasMoreBelow` fica `true`.
- **Sem pulo na tela**: o card do deck ganha altura fixa (`itemExtent`), com o nome em até 2 linhas e o espaço do selo "Top %" sempre reservado. Assim, quando 20 itens saem do topo, o app desconta `20 × itemExtent` da posição da rolagem (`jumpTo`), e o card que estava na tela não se mexe. Isso também deixa a rolagem mais leve.
- Os indicadores de carregamento aparecem em cima e embaixo, conforme a direção.
- Ao trocar a ordenação, o sentido ou a busca, a janela recomeça do topo, como hoje (`_resetAndLoad`).
- Na busca, a janela não se aplica: o resultado continua vindo inteiro, como hoje.
- Também corrige um detalhe: `_SelectedTab` e `_onTapChange` são criados dentro do `build`. Passam a ficar no `State`.

## 3. Splash screen

### Diagnóstico

No Android 12+, a splash nativa só tem **uma cor de fundo**, **um ícone central** recortado em círculo (só ~2/3 do ícone aparecem) e, opcionalmente, uma **imagem de marca** pequena embaixo. Hoje, o `flutter_native_splash` usa `ForgeBaseSplash.png` (a arte quadrada inteira) como ícone. Por isso a logo aparece cortada, como na print.

### Propostas (no protótipo)

| | Proposta | Como funciona |
|---|---|---|
| A | **Emblema** | Só nativa: fundo `#1C1B22`, `ForgeBaseIcon.png` no centro (já é redondo, então nada é cortado) e o letreiro `ForgeBase.png` como imagem de marca embaixo. |
| B | **Forja** | A nativa da proposta A, seguida de uma tela Flutter curta (cerca de 1,5 s, sem esperar rede): fundo com o gradiente do app, o emblema surgindo com brilho dourado, o letreiro subindo e uma barra de progresso. |
| C | **Arte em tela cheia** | A nativa da proposta A, seguida de uma tela Flutter com a arte `ForgeBaseSplash.png` ocupando toda a tela, escurecida embaixo, com um indicador de carregamento. |
| D | **Letreiro** | Só nativa: fundo roxo escuro e o letreiro amarelo no centro, dentro do círculo seguro, sem o emblema. |

**Decisão: proposta D (Letreiro)**, só com a splash nativa. Nenhuma tela Flutter nova.

### Implementação

- **Fundo:** `#2A1A4A` em todas as versões do Android, com o modo escuro igual ao claro.
- **Imagem nova `assets/splash/forgebase_splash_wordmark.png`:** o letreiro amarelo de `ForgeBase.png`, centralizado numa tela quadrada transparente.
  - O letreiro ocupa no máximo ~60% da largura, para caber inteiro no círculo visível do Android 12+ (~2/3 do ícone).
  - O PNG é gerado a partir do `ForgeBase.png`, sem redesenhar.
- **Bloco `flutter_native_splash` do `pubspec.yaml`:**
  - sai o `background_image`;
  - `color` e `android_12.color` passam a `#2A1A4A`;
  - `image` e `android_12.image` apontam para a imagem nova;
  - `icon_background_color` também fica `#2A1A4A`, e o mesmo vale para os campos `_dark`.
- **Gerar os arquivos nativos:** `dart run flutter_native_splash:create`, que regera os `drawable*` e os `styles.xml`.
- **Imagens antigas:** o `ForgeBaseSplash.png` continua em `assets/`, mas deixa de ser usado pela splash.
- **Rodapé do protótipo:** o texto pequeno embaixo não entra, porque a splash nativa não aceita texto.

## 4. Arquivos previstos

- `pubspec.yaml`: `google_sign_in` e o bloco `flutter_native_splash`.
- `lib/utils/_auth_services.dart`: `signInWithGoogle`, `completeProfile` e a reautenticação conforme o provedor.
- `lib/pages/login.dart`: o botão do Google.
- `lib/pages/complete_profile.dart` (nova) e a rota em `forgebase.dart`, junto com a decisão da rota inicial.
- `lib/pages/edituser.dart`: esconder a troca de senha para quem só tem Google.
- `lib/pages/home.dart`: a janela deslizante.
- `lib/components/card.dart`: a altura fixa.
- `assets/translations/*.json`: os textos novos.
- `specs/00-project-context.md`: as rotas, o fluxo de login e os débitos (busca sem `limit`).

Nada muda nas regras do Firestore.

## 5. Decisões

1. Splash: proposta D (Letreiro), só nativa.
2. Facebook fica fora; esta spec trata só do Google.

## Como testar

- **Google, primeiro acesso**: entrar com uma conta Google nova leva a Completar cadastro. Uma chave inválida mostra erro. Depois de salvar, o documento `users/{email}` é criado e o app abre na Home.
- **Google, conta existente**: o app entra direto e aplica o idioma salvo.
- **Google, cancelar** a seleção de conta: nada acontece.
- **Fechar o app no Completar cadastro**: ao abrir de novo, ele volta para essa tela.
- **Excluir conta Google**: a exclusão pede o Google, e não a senha.
- **Paginação**: rolar mais de 100 decks para baixo e voltar ao topo. A lista recarrega para cima, nunca guarda mais de 60 decks e não dá saltos visíveis. Trocar a ordenação volta ao topo.
- **Splash**: abrir o app num Android 12+ e num abaixo do 12. Nada pode aparecer cortado.
