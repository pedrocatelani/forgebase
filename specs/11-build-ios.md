# 11 · Build iOS no GitHub Actions

Status: **implementado, aguardando validação do dev**
Branch: `feat/ios-build`

## Objetivo

Compilar o app para iOS no CI e gerar um `.ipa` **não assinado** para distribuir à comunidade local, para testes e validação. Não há publicação na App Store nem conta Apple Developer paga.

## Diagnóstico

O projeto iOS existia, mas nunca tinha sido compilado, porque o desenvolvimento é feito no Windows:

- `firebase_options.dart` lançava `UnsupportedError` no iOS, e `main.dart` chama essas opções na inicialização. O app fecharia ao abrir.
- Não havia app iOS no Firebase, nem `GoogleService-Info.plist`.
- O `Info.plist` não tinha a configuração do Google Sign-In (`GIDClientID` e a URL scheme `REVERSED_CLIENT_ID`).
- Faltavam as descrições de permissão da câmera (`mobile_scanner`) e da galeria (`image_picker`). Sem elas, o iOS fecha o app ao pedir o acesso.
- O deployment target era iOS 12.0. O `cloud_firestore` 5.x e o `firebase_core` 3.x exigem iOS 13.
- Não havia `ios/Podfile`, que só é gerado ao compilar num Mac.

## Mudanças

### Firebase
- App iOS `forgebase (ios)` registrado no projeto `forgebase-88b12` com o bundle id `com.example.forgebase`, igual ao `applicationId` do Android. App ID: `1:355471257330:ios:7f3140212f4e2e98e86a6b`.
- `ios/Runner/GoogleService-Info.plist` versionado, como já acontece com o `google-services.json`. As chaves do Firebase não são segredos: o acesso é controlado pelas regras do Firestore. O app não lê o plist em tempo de execução, porque as opções vêm do `firebase_options.dart`. Ele fica no repositório como fonte dos valores.
- `firebase_options.dart`: opções `ios` adicionadas.
- `firebase.json`: entradas `ios` adicionadas, no formato do FlutterFire CLI.

### Projeto iOS
- `Info.plist`: `GIDClientID`, `CFBundleURLTypes` com o `REVERSED_CLIENT_ID`, `NSCameraUsageDescription` e `NSPhotoLibraryUsageDescription`. As descrições estão em pt-BR, o idioma padrão do app.
- Deployment target 13.0 no `project.pbxproj` e no `AppFrameworkInfo.plist`.
- `ios/Podfile` criado a partir do template do Flutter com `platform :ios, '13.0'`. O `post_install` força 13.0 nos pods.
- `Debug.xcconfig` e `Release.xcconfig` passam a incluir os xcconfig do CocoaPods.

### Workflow `.github/workflows/ios-build.yml`
- Gatilhos: push na `master` (inclui o merge de PRs) e execução manual (`workflow_dispatch`, que só aparece depois que o arquivo chega à `master`). PRs não disparam o build, para não compilar duas vezes.
- Runner `macos-latest`, Flutter fixado na **3.29.0**, a mesma versão usada localmente.
- `flutter build ios --release --no-codesign`, com o build number igual ao `github.run_number`.
- Monta o `.ipa` (`Payload/Runner.app` compactado) e o publica como artefato `forgebase-ios-unsigned`, com retenção de 30 dias.
- O primeiro build é lento, porque o Firestore compila o gRPC em C++. As builds seguintes usam o cache de pub e CocoaPods.

## Distribuição para os testadores

Um `.ipa` não assinado não instala direto no iPhone. Cada testador assina o arquivo com o próprio Apple ID gratuito:

1. Baixa o artefato do workflow (aba Actions › execução › Artifacts) e extrai o `.ipa`.
2. Instala com o **Sideloadly** (Windows ou macOS) ou o **AltStore**, entrando com o próprio Apple ID.
3. No iPhone: Ajustes › Geral › VPN e Gerenciamento de Dispositivos › confiar no perfil. No iOS 16 ou mais, também é preciso ativar o **Modo de Desenvolvedor** (Ajustes › Privacidade e Segurança).

Limitações da assinatura com conta gratuita:
- O app expira em **7 dias** e precisa ser reassinado. O AltStore renova sozinho se o computador estiver na mesma rede.
- No máximo 3 apps instalados desse jeito por Apple ID.
- O Sideloadly e o AltStore trocam o bundle id. Se o login com Google falhar por isso, o login por e-mail continua funcionando.

Para uma distribuição sem essas limitações (TestFlight ou Ad Hoc), é preciso uma conta Apple Developer paga (US$ 99 por ano), um bundle id próprio e os certificados como secrets do workflow. Isso fica fora desta spec.

## Validação (dev)

1. Confirmar que o workflow termina verde e gera o artefato. A validação foi feita no PR #42, antes da remoção do gatilho de PR: build verde em 24 min e artefato de ~24 MB.
2. Instalar o `.ipa` num iPhone via Sideloadly ou AltStore e testar:
   - abertura do app e splash;
   - login por e-mail e login com Google;
   - scanner de QR (permissão da câmera);
   - troca da foto de perfil (permissão da galeria);
   - página do Master Vault (WebView).
