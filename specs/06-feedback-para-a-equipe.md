# 06 · Feedback para a equipe

Status: **aprovado para implementação**
Branch: `feat/feedback`
Trello: [Feedback para a equipe + Mudanças de design](https://trello.com/c/3g3JBkQp/28-feedback-para-a-equipe-mudancas-de-design)
Protótipo: [ForgeBase · Feedback para a equipe (protótipo)](https://claude.ai/artifact/7YBXfG63pNPD42qqERyZRf)

## Objetivo

Um canal dentro do app para o usuário enviar feedback, críticas, sugestões ou melhorias, registrado no Firestore. Itens do checklist do card:

1. Flag de admin para a equipe.
2. Tela de feedback do usuário.
3. Usuários com a flag de admin listam e visualizam os feedbacks.

4. Mudanças de design (aprovadas no protótipo): novo visual da tela de Configurações (3.1) e da navbar inferior (3.0), em todas as telas que a usam.

## 1. Flag de admin

- Campo `is_admin: true` (bool) no documento `users/{email}`. Sem o campo, o usuário não é admin.
- É gravado **só pelo console do Firebase**, pela equipe. O app nunca grava esse campo.
- As regras impedem que o usuário crie ou altere o próprio `is_admin` (seção 4). Sem isso, qualquer um viraria admin com um `update`, porque hoje o dono pode atualizar o próprio documento.
- Não usamos *custom claims* do Firebase Auth porque exigiriam um backend com o Admin SDK, que o projeto não tem.
- Excluir a conta apaga o documento e, com ele, a flag.

Leitura no app: `FirebaseColletion.isAdmin(email)` → `Future<bool>` (`data()?['is_admin'] == true`). A flag só controla o que aparece na tela. Quem protege os dados são as regras.

## 2. Modelo de dados: `feedbacks/{id automático}`

| Campo | Tipo | Descrição |
|---|---|---|
| `user_email` | string | E-mail do autor, igual ao do token |
| `user_name` | string | `displayName` no momento do envio (até 100 caracteres; `''` se não houver) |
| `category` | string | `SUGGESTION` \| `IMPROVEMENT` \| `CRITICISM` \| `BUG` \| `OTHER` |
| `message` | string | De 10 a 1000 caracteres, com `trim()` |
| `language` | string | Idioma do app no envio (`pt-BR` \| `en` \| `es`), para a equipe saber em que língua responder |
| `status` | string | `new` (no envio) \| `read` |
| `created_at` | timestamp | `FieldValue.serverTimestamp()` |

Rótulos das categorias: Sugestão, Melhoria, Crítica, Problema e Outro.

## 3. Telas

Protótipo navegável com as 4 telas no link acima. As telas seguem o visual atual: `CustomBackground`, Cinzel nos títulos, botões `#39364B` com altura 60, ação principal `#8A109F` e destaque `#FFB800`.

### 3.0 Navbar inferior (`ForgebaseCrystalNavigationBar`)

Novo visual, igual ao protótipo, em todas as telas que já usam o componente: `home`, `user`, `settings`, `deck` e `idscanner`.

- Mantém o nome da classe e a API (`currentIndex`, `onTap`), para que as telas não mudem.
- Passa a ser um widget próprio, porque o indicador de pílula não sai do `crystal_navigation_bar`. Se o pacote ficar sem uso, ele sai do `pubspec.yaml` e do contexto.
- Barra flutuante com altura 64, `BorderRadius.circular(32)`, margem de 24 nas laterais e 24 embaixo (dentro de `SafeArea`), fundo `#494848` com 85% de opacidade e `BackdropFilter` com blur leve.
- 3 itens distribuídos (`spaceAround`), na ordem `home`, `user`, `settings`. Os ícones são `Icons.home_outlined`, `Icons.person_outline` e `Icons.settings_outlined`, com 26 px e área de toque de pelo menos 44 px.
- Item **selecionado**: pílula atrás do ícone com `#8A50EE` a 25% de opacidade, raio 22, padding 10, e ícone `#B692F6`. A troca usa `AnimatedContainer` de 200 ms.
- Item **não selecionado**: ícone `#8A50EE`, sem fundo.
- `Semantics`/`tooltip` com o nome de cada aba (chaves novas `NAV.HOME`, `NAV.USER` e `NAV.SETTINGS`).

### 3.1 Configurações (`/settings`)

- Título "Configurações" centralizado, em Cinzel 24 e peso 700 (`GoogleFonts.cinzel`), com 96 px de espaço no topo, como no protótipo.
- Ordem dos itens: Idioma, Enviar feedback, Feedbacks recebidos (só admin) e Sobre nós.
- Os botões "Enviar feedback" e "Feedbacks recebidos" são preenchidos (`#39364B`, altura 60 e raio 18). O ícone do primeiro é um balão âmbar (`#FFB800`, `Icons.chat_bubble_outline`); o do segundo é um escudo lilás (`#B692F6`, `Icons.verified_user_outlined`), com o selo âmbar da contagem à direita do texto (fica oculto quando a contagem é 0).
- "Sobre nós" continua transparente, com `Icons.help_outline`.
- Novo botão **Enviar feedback** (ícone de balão), abaixo do idioma, que abre `/feedback`.
- Novo botão **Feedbacks recebidos** (ícone de escudo), **só para admin**. Ele mostra um selo com o número de feedbacks `new` (consulta `count()`) e abre `/admin/feedbacks`.
- `isAdmin` é lido no `initState`. Enquanto não carrega, o botão de admin não aparece.
- Aproveitar e traduzir os textos fixos "Settings" e "About Us" (débito 9 do contexto).

### 3.2 Enviar feedback (`/feedback`), tela do usuário

- AppBar com o botão de voltar e o título "Enviar feedback". Abaixo, um texto curto de introdução.
- **Tipo**: chips de seleção única (`ChoiceChip`). O padrão é Sugestão.
- **Mensagem**: `TextField` com várias linhas, `maxLength: 1000`, contador `x/1000` e a dica "Mínimo de 10 caracteres".
- Aviso: o nome e o e-mail vão junto com a mensagem.
- Botão **Enviar**: desabilitado se a mensagem tiver menos de 10 caracteres (após `trim()`). Durante o envio mostra um spinner e o texto "Enviando…" e faz guarda contra toque duplo (`_isSending`).
- **Sucesso**: SnackBar "Feedback enviado. Obrigado por ajudar o ForgeBase!", limpa o formulário e mantém a tela aberta.
- **Erro**: SnackBar com mensagem genérica e o texto preservado.
- **Anti-spam simples no cliente**: depois de um envio, novo envio só após 60 s. Nesse intervalo aparece a SnackBar "Aguarde um pouco antes de enviar outro feedback".

### 3.3 Feedbacks recebidos (`/admin/feedbacks`), só admin

- AppBar "Feedbacks" e um selo "Admin".
- Filtros em chips: **Todos**, **Novos** e **Lidos**, com a contagem de cada um (`count()`).
- Lista paginada de 20 em 20 (`orderBy('created_at', descending: true)` + `startAfterDocument`), com o botão "Carregar mais". Cada item mostra:
  - o selo da categoria, com cor por tipo;
  - a data e hora;
  - o marcador "Novo";
  - o nome;
  - a mensagem truncada em 2 linhas.
- Lista vazia: "Nenhum feedback por aqui."
- Ao abrir, se `isAdmin` for false, volta para `/settings`. As regras negam a leitura de qualquer forma.

### 3.4 Detalhe (`/admin/feedback`, argumento `{"id": docId}`), só admin

- Selos da categoria e do status.
- Cartão do autor: avatar, nome, e-mail com o botão **Copiar** (`Clipboard`), data de envio e idioma do app. O avatar é a foto de perfil do autor (`users.user_image`, base64, lida com `getUserImage`) quando ele tem uma; sem foto, com a conta excluída ou se a imagem não decodificar, mostra as iniciais. A foto é a atual do perfil, não a do momento do envio.
- A mensagem completa.
- Botão principal **Marcar como lido** / **Marcar como novo**, que alterna `status`.
- Botão secundário **Responder por e-mail**: `mailto:` via `url_launcher`, que já é dependência do projeto.
- Ao voltar, a lista recarrega os contadores.

### Rotas novas (`forgebase.dart`)

`/feedback`, `/admin/feedbacks` e `/admin/feedback`. Nenhuma delas tem navbar: são telas empilhadas com botão de voltar, como `/edituser`.

## 4. Regras do Firestore (`firestore.rules`)

```
function isAdmin() {
  return signedIn()
    && get(/databases/$(database)/documents/users/$(authEmail())).data.get('is_admin', false) == true;
}

match /users/{userEmail} {
  allow read: if signedIn() && (authEmail() == userEmail || isAdmin());
  allow delete: if signedIn() && authEmail() == userEmail;
  // create: inalterado (is_admin fora de hasOnly, logo proibido na criação)
  allow update: if signedIn()
    && authEmail() == userEmail
    && request.resource.data.user == resource.data.user
    && request.resource.data.keys().hasOnly(['user', 'api_key', 'user_image', 'language', 'is_admin'])
    && request.resource.data.get('is_admin', false) == resource.data.get('is_admin', false);
}

match /feedbacks/{feedbackId} {
  allow create: if signedIn()
    && request.resource.data.keys().hasOnly(['user_email', 'user_name', 'category', 'message', 'language', 'status', 'created_at'])
    && request.resource.data.keys().hasAll(['user_email', 'user_name', 'category', 'message', 'language', 'status', 'created_at'])
    && request.resource.data.user_email == authEmail()
    && request.resource.data.user_name is string && request.resource.data.user_name.size() <= 100
    && request.resource.data.category in ['SUGGESTION', 'IMPROVEMENT', 'CRITICISM', 'BUG', 'OTHER']
    && request.resource.data.message is string
    && request.resource.data.message.size() >= 10 && request.resource.data.message.size() <= 1000
    && request.resource.data.language in ['pt-BR', 'en', 'es']
    && request.resource.data.status == 'new'
    && request.resource.data.created_at == request.time;

  allow read: if isAdmin();

  allow update: if isAdmin()
    && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status'])
    && request.resource.data.status in ['new', 'read'];

  allow delete: if false;
}
```

- O admin com `is_admin` continua podendo atualizar o próprio perfil, porque o valor fica inalterado.
- Cada leitura de `feedbacks` pelo admin custa um `get` extra (`isAdmin`), o que é aceitável para o volume esperado.
- Publicar com `firebase deploy --only firestore:rules,firestore:indexes` depois da revisão.

## 5. Índice composto

O filtro Novos/Lidos com a ordenação por data exige um índice. Criar `firestore.indexes.json` e referenciá-lo em `firebase.json` (`"firestore": {"rules": "firestore.rules", "indexes": "firestore.indexes.json"}`):

```json
{
  "indexes": [
    {
      "collectionGroup": "feedbacks",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "created_at", "order": "DESCENDING" }
      ]
    }
  ],
  "fieldOverrides": []
}
```

## 6. Código

| Arquivo | Mudança |
|---|---|
| `lib/utils/_firebase_collections.dart` | `isAdmin`, `sendFeedback`, `getFeedbacks({status, startAfter})`, `countFeedbacks({status})`, `getFeedback(id)`, `setFeedbackStatus(id, status)` |
| `lib/utils/feedback_category.dart` | Enum `FeedbackCategory` com o valor no Firestore, a chave de tradução, o ícone e a cor do selo |
| `lib/pages/feedback.dart` | Tela 3.2 |
| `lib/pages/admin_feedbacks.dart` | Tela 3.3 |
| `lib/pages/admin_feedback_detail.dart` | Tela 3.4 |
| `lib/pages/settings.dart` | Botões novos, leitura de `isAdmin` e tradução de "Settings" e "About Us" |
| `lib/pages/forgebase.dart` | Rotas |
| `lib/components/crystal_nav_bar.dart` | Navbar nova (3.0) |
| `assets/translations/*.json` | Seção nova `FEEDBACK` (nos 3 idiomas, mantendo o BOM onde houver) as chaves `SETTINGS`/`ABOUT_US` e a seção `NAV` |
| `firestore.rules`, `firestore.indexes.json`, `firebase.json` | Seções 4 e 5 |
| `specs/00-project-context.md` | Rotas, modelo de dados (`is_admin` e `feedbacks`), regras, índice, componentes (navbar), stack (pacote removido) e débito 9 |

## 7. Riscos e decisões

- **Spam**: as regras não conseguem limitar a frequência de envio sem um documento auxiliar. Fica só o limite de 60 s no cliente e o teto de 1000 caracteres. Se virar problema, outra spec pode criar um registro `feedback_meta/{email}` com o último envio, validado nas regras.
- **Privacidade**: o feedback guarda o nome e o e-mail, e o usuário é avisado na tela. **Decidido (2026-12-05): ao excluir a conta, os feedbacks permanecem.** `deleteUser` não mexe em `feedbacks`.
- **Leitura de `users` por admin**: necessária para a foto do autor. As regras não filtram campos, então o admin lê o documento inteiro, inclusive `api_key` (débito 1). A equipe já tem esse acesso pelo console, e o app só usa `user_image`.
- **Admins iniciais**: depois do deploy, marcar `is_admin: true` à mão nos documentos dos 4 integrantes.

## Como testar

1. Usuário comum: Configurações mostra só "Enviar feedback". Envie um feedback e confira o documento em `feedbacks` com `status: new` e `created_at`.
2. Mensagem com menos de 10 caracteres: o botão fica desabilitado. Um segundo envio antes de 60 s mostra o aviso.
3. Tente escrever `is_admin: true` no próprio usuário, pelo app ou por um script com o token do usuário: o Firestore nega.
4. Marque `is_admin: true` no console: Configurações mostra "Feedbacks recebidos" com o selo. A lista, os filtros, a paginação e o detalhe funcionam.
5. No detalhe: marque como lido e como novo, copie o e-mail e responda por e-mail.
6. Navbar: em Home, Usuário, Configurações, Deck e Scanner, a aba atual aparece com a pílula, e a navegação continua funcionando.
7. Usuário comum abrindo `/admin/feedbacks`: volta para Configurações, e uma leitura direta de `feedbacks` é negada.
8. `flutter analyze` e `flutter test`.
