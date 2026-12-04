# Spec: endurecimento das regras do Firestore

- **Branch:** `fix/FirestoreRules`
- **Trello:** sem card
- **Origem:** débito técnico 2 e questão em aberto 1 do [00-project-context.md](00-project-context.md)

## Problema

A regra de `decks` permite que qualquer usuário autenticado crie, altere, reatribua ou apague qualquer deck. As regras de posse (seção 5 do 00-project-context) só são aplicadas no cliente. A regra de `users` não restringe quais campos podem ser gravados. O cadastro e o login usam o e-mail como foi digitado, mas a regra compara o ID do documento com `request.auth.token.email`, que o Firebase Auth guarda em minúsculas. Um e-mail digitado com maiúsculas gera um documento inacessível.

## Fora do escopo

- Proteger a API Key da DoK (exige Cloud Functions e o plano Blaze, então terá spec própria).
- Validar o tipo de cada campo estatístico do deck.
- Testes automatizados das regras (a validação é manual, no Rules Playground).
- Migrar documentos `users` legados com ID em maiúsculas.

## Mudanças

### 1. `firestore.rules`

Funções auxiliares: `signedIn()` e `authEmail()` (`request.auth.token.email`).

**`users/{userEmail}`**
- `read`, `delete`: `signedIn() && authEmail() == userEmail`.
- `create`: dono, com `data.user == userEmail` e `keys().hasOnly(['user', 'api_key', 'user_image', 'language'])`.
- `update`: dono, com `hasOnly` igual ao create e `data.user` inalterado.

**`decks/{deckId}`**
- `read`: `signedIn()` (ranking global).
- `create`: `signedIn()`, com `data.user_email == authEmail()` e `data.vaulId == deckId`.
- `update`: `signedIn()`, com `data.vaulId == resource.data.vaulId` e uma das condições:
  - **dono atualiza/mantém**: `resource.data.user_email == authEmail()` e `data.user_email == authEmail()`;
  - **dono abandona**: `resource.data.user_email == authEmail()` e `data.user_email == ''`;
  - **reivindicar abandonado**: `resource.data.user_email == ''` e `data.user_email == authEmail()`.
- `delete`: negado (o app nunca apaga decks).

O fallback `/{document=**}` continua negando tudo. Mantenha a indentação consistente (há uma tabulação misturada no arquivo atual).

### 2. `firebase.json`

Acrescentar `"firestore": { "rules": "firestore.rules" }` ao objeto raiz, preservando a seção `"flutter"` intacta.

### 3. Código Dart

| Arquivo | Mudança |
|---|---|
| `lib/utils/_auth_services.dart` `register` | Normalizar o e-mail com `trim().toLowerCase()` antes de criar a conta, gravar `user` e chamar `insertUser`. |
| `lib/utils/_auth_services.dart` `login` | Normalizar o e-mail com `trim().toLowerCase()` antes do `signInWithEmailAndPassword`. Ler o idioma usando `credential.user!.email!`. |
| `lib/utils/_firebase_collections.dart` `deleteUserDocument` | Fazer `await` no `delete()`. Hoje, sem o `await`, a conta do Auth pode ser apagada antes e a exclusão do documento falha por permissão. |

Nenhuma outra escrita precisa mudar: todas as operações atuais (`insertDeck`, `saveDeck`, `saveOrUpdateDeck`, `unlinkDecksUser`, `updateApiKey`, `updateUserLanguage`, `uploadUserImage`, `insertUser`) se encaixam nas regras acima.

### 4. Documentação

Atualizar o [00-project-context.md](00-project-context.md): tabela "Regras de segurança", remoção da observação sobre o `firebase.json` sem seção `firestore`, débito 2 resolvido (remover da tabela ou marcar como resolvido) e questão em aberto 1 movida para "Decididas".

## Validação manual (Rules Playground)

No console Firebase → Firestore → Rules → Playground, com usuário autenticado `a@x.com` (provider password, `email` no token):

| # | Operação | Documento / dados | Esperado |
|---|---|---|---|
| 1 | get | `decks/D1` | permitido |
| 2 | create | `decks/D1` `{vaulId: 'D1', user_email: 'a@x.com'}` | permitido |
| 3 | create | `decks/D1` `{vaulId: 'D1', user_email: 'b@x.com'}` | negado |
| 4 | create | `decks/D1` `{vaulId: 'D2', user_email: 'a@x.com'}` | negado |
| 5 | update | `decks/D1` dono `a@x.com` → `{sas: 80, user_email: 'a@x.com'}` | permitido |
| 6 | update | `decks/D1` dono `b@x.com` → qualquer dado | negado |
| 7 | update | `decks/D1` dono `''` → `user_email: 'a@x.com'` | permitido |
| 8 | update | `decks/D1` dono `a@x.com` → `user_email: ''` | permitido |
| 9 | update | `decks/D1` dono `''` → `user_email: 'b@x.com'` | negado |
| 10 | delete | `decks/D1` dono `a@x.com` | negado |
| 11 | get | `users/a@x.com` | permitido |
| 12 | get | `users/b@x.com` | negado |
| 13 | create | `users/a@x.com` com os 4 campos | permitido |
| 14 | update | `users/a@x.com` com campo extra `admin: true` | negado |
| 15 | get | `outra/qualquer` | negado |

Depois do deploy (`firebase deploy --only firestore:rules`), teste no app: cadastro com e-mail em maiúsculas, login, adicionar deck por ID, sincronizar com a DoK, trocar idioma e foto, e excluir conta.
