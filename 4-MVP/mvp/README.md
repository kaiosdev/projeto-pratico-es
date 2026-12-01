<div align="center">

# 🧘 Slow Down — MVP

*Guia de Execução e Arquitetura do Produto*

<img src="https://img.shields.io/badge/Frontend-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
<img src="https://img.shields.io/badge/Backend-Node.js-339933?style=for-the-badge&logo=nodedotjs&logoColor=white" alt="Node.js">
<img src="https://img.shields.io/badge/Banco-MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white" alt="MySQL">
<img src="https://img.shields.io/badge/Auth-Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase">

</div>

Guia único do MVP: como o app funciona por baixo dos panos e o passo a passo para colocar tudo rodando na sua máquina. Os READMEs específicos de [`backend/`](backend/README.md) e [`frontend/`](frontend/README.md) continuam existindo para detalhes de cada parte; este arquivo é o ponto de partida.

## Sumário

- [Visão geral](#visão-geral)
- [Como as peças se conectam](#como-as-peças-se-conectam)
- [O que já funciona de verdade vs. o que ainda é simulado](#o-que-já-funciona-de-verdade-vs-o-que-ainda-é-simulado)
- [Estrutura de pastas](#estrutura-de-pastas)
- [Pré-requisitos](#pré-requisitos)
- [Passo a passo — Backend](#passo-a-passo--backend)
- [Passo a passo — Frontend](#passo-a-passo--frontend)
- [Gerar o APK](#gerar-o-apk)
- [Roteiro para a apresentação](#roteiro-para-a-apresentação)
- [Rodando os testes automatizados](#rodando-os-testes-automatizados)
- [Práticas de Engenharia de Software aplicadas](#práticas-de-engenharia-de-software-aplicadas)
- [Segurança: leia antes de subir para o GitHub](#segurança-leia-antes-de-subir-para-o-github)
- [Erros comuns](#erros-comuns)
- [O que falta fazer](#o-que-falta-fazer)

## Visão geral

O **Slow Down** é um app de apoio ao cuidado contra o burnout: registro de humor, meditação, um pet virtual que evolui com o autocuidado do usuário, monitoramento de frequência cardíaca e conteúdo em áudio.

O projeto é dividido em duas partes que rodam separadamente e conversam por HTTP:

| Parte | Tecnologia | Onde fica |
| --- | --- | --- |
| **Frontend** | Flutter (Android/iOS/Web) | `frontend/` |
| **Backend** | Node.js + Express + MySQL | `backend/` |
| **Autenticação** | Firebase Authentication (e-mail/senha + Google) | usada pelos dois lados |

## Como as peças se conectam

```
┌─────────────┐        Firebase Auth         ┌──────────────────┐
│   Flutter   │ ────────────────────────────▶ │  Firebase (login)│
│  (frontend) │ ◀──────────────────────────── │  e-mail ou Google│
└──────┬──────┘        token JWT              └──────────────────┘
       │
       │ POST /auth/sync  (Authorization: Bearer <token>)
       ▼
┌─────────────┐                               ┌──────────────────┐
│   Node.js   │ ────────────────────────────▶ │      MySQL       │
│  (backend)  │        salva/lê o usuário      │  tabela `users`  │
└─────────────┘                               └──────────────────┘
```

Passo a passo do login (é o fluxo mais importante para entender o projeto):

1. O usuário digita e-mail/senha (ou toca em "Continuar com Google") na tela de login do Flutter.
2. O Flutter autentica diretamente com o **Firebase** — é o Firebase que valida a senha, não o backend Node.js.
3. O Firebase devolve um **token JWT**. O app guarda esse token localmente (`SessionManager`, via `shared_preferences`).
4. O app faz `POST /auth/sync` para o backend Node.js, enviando o token no cabeçalho `Authorization: Bearer <token>`.
5. O backend valida o token com o **Firebase Admin SDK** e verifica se aquele usuário já existe na tabela `users` do MySQL. Se não existir, cria; se existir, retorna os dados salvos (nome, plano, etc.).
6. O app salva o `id` retornado pelo MySQL e passa a usá-lo como identificador interno do usuário.

Ou seja: **o Firebase cuida de "quem é o usuário"; o MySQL guarda "o que sabemos sobre esse usuário" dentro do app** (plano, dados de perfil, etc.).

Todas as chamadas ao backend passam por um único lugar no código Flutter — `ApiConfig.baseUrl` (`frontend/lib/src/services/api_config.dart`) — então trocar o endereço do backend (por exemplo, ao publicar em produção) é uma alteração em um arquivo só.

## O que já funciona de verdade vs. o que ainda é simulado

O MVP tem bastante coisa clicável, mas nem tudo está conectado a um backend real. Isso é intencional (permite validar a experiência antes de construir a infraestrutura completa), mas é importante saber a diferença:

**Funciona de ponta a ponta (frontend ↔ backend/Firebase real):**
- Cadastro e login por e-mail/senha (Firebase Auth)
- Login com Google
- Sincronização do usuário com o MySQL (`POST /auth/sync`)
- Recuperação de senha por e-mail (Firebase Auth)
- Verificação do cadastro por código (OTP): `POST /auth/send-otp` gera um código aleatório de 6 dígitos (só o hash SHA-256 fica no banco), válido por 15 minutos, com limite de 5 tentativas e de 1 reenvio por minuto. Sem SMTP configurado no `.env`, o código aparece no terminal da API (modo desenvolvimento)
- Registro de humor diário: salvo no aparelho (funciona offline) e sincronizado com o MySQL (`/humor`); histórico e termômetro emocional
- Perfil e plano Premium do usuário logado, via API (`GET /usuarios/me`, `PUT /usuarios/me/plano`)
- Sons ambiente e sleepcasts com áudio real (`audioplayers`), com controle de volume
- Lembrete diário local (`flutter_local_notifications`) no horário escolhido

**Simulado / com dados de exemplo (funciona na tela, mas não é real ainda):**
- Chatbot de apoio emocional: respostas geradas por regras locais, sem IA de verdade
- Leitura de BPM: valor simulado (a integração com Apple Health / Health Connect está desativada em `frontend/lib/screens/health_service.dart`)
- Assinatura Premium: sem cobrança real (sem gateway de pagamento)
- Notificações push (Firebase Cloud Messaging) e downloads offline reais: guardam apenas o *estado* localmente
- Relatório (meditação e BPM com dados de exemplo) e comunidade (dados locais)

Cada uma dessas telas tem um comentário no topo do arquivo explicando exatamente o que falta para se tornar real — é o primeiro lugar para olhar antes de implementar a versão completa de qualquer uma delas.

## Estrutura de pastas

```
4-MVP/
├── mvp/
│   ├── backend/          # API Node.js + Express
│   │   ├── src/
│   │   │   ├── config/       # Conexão MySQL e inicialização do Firebase Admin
│   │   │   ├── controllers/  # Lógica de cada rota
│   │   │   ├── middlewares/  # Validação do token Firebase
│   │   │   ├── models/       # Acesso ao banco (camada Model do MVC)
│   │   │   ├── routes/       # Definição das rotas HTTP
│   │   │   └── server.js     # Ponto de entrada
│   │   ├── database.sql      # Script de criação do banco
│   │   └── .env.example      # Modelo das variáveis de ambiente
│   └── frontend/         # App Flutter
│       ├── lib/
│       │   ├── screens/        # Uma tela por arquivo
│       │   └── src/
│       │       ├── providers/    # Estado global (Riverpod)
│       │       ├── repositories/ # Chamadas HTTP organizadas por domínio
│       │       ├── services/     # Sessão, config de API, autenticação
│       │       └── utils/        # Validadores (regras de negócio puras, testáveis)
│       └── test/            # Testes automatizados (unitários e de widget)
├── docs/                 # Documentação complementar
└── prints/               # Capturas de tela do app
```

## Pré-requisitos

Instale antes de começar:

- **Flutter SDK** (canal stable) — [flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install)
- **Node.js** 18 ou superior e **npm**
- **MySQL** 8 (local ou em nuvem)
- Uma conta no **Firebase** com um projeto criado ([console.firebase.google.com](https://console.firebase.google.com))
- Android Studio ou Xcode, se for testar em emulador/dispositivo

## Passo a passo — Backend

1. **Instale as dependências**
   ```bash
   cd 4-MVP/mvp/backend
   npm install
   ```

2. **Crie o banco de dados**

   Rode o script `database.sql` no seu MySQL (via linha de comando, MySQL Workbench, DBeaver, etc.). Ele cria o banco `slowdown_db` e a tabela `users`.

3. **Configure as variáveis de ambiente**

   Copie o modelo e preencha com os dados do seu MySQL local:
   ```bash
   cp .env.example .env
   ```
   Edite `.env` com `DB_USER`, `DB_PASSWORD` e `DB_NAME` corretos para o seu ambiente.

4. **Baixe a credencial do Firebase Admin SDK**

   No [Firebase Console](https://console.firebase.google.com) → Configurações do projeto → Contas de serviço → **Gerar nova chave privada**. Isso baixa um arquivo `.json`.

   Salve esse arquivo **exatamente** como `firebase-service-account.json` dentro de `backend/` (na raiz da pasta backend, não em nenhuma subpasta). O nome importa: é o que está gitignorado, e é o que `FIREBASE_SERVICE_ACCOUNT_PATH` no `.env` espera encontrar.

   > Esse arquivo é uma credencial sensível — nunca deve ser commitado. Veja a seção [Segurança](#segurança-leia-antes-de-subir-para-o-github) abaixo.

5. **Suba o servidor**
   ```bash
   npm run dev
   ```
   Se tudo estiver certo, o terminal mostra a porta em que o servidor está rodando e a confirmação de conexão com o MySQL.

## Passo a passo — Frontend

1. **Instale as dependências**
   ```bash
   cd 4-MVP/mvp/frontend
   flutter pub get
   ```

2. **Configure o Firebase no app**

   O projeto já usa o pacote `firebase_core`. Se for usar seu próprio projeto Firebase (em vez do que já está configurado), rode a CLI do FlutterFire para regenerar `lib/firebase_options.dart`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Isso também baixa o `google-services.json` (Android) e o `GoogleService-Info.plist` (iOS) automaticamente.

3. **Aponte o app para o backend**

   A URL da API é definida na hora de rodar ou gerar o APK, sem editar código, pelo parâmetro `API_BASE_URL` (padrão: `http://10.0.2.2:3000`, que serve ao emulador Android):

   | Ambiente | Como rodar |
   | --- | --- |
   | Emulador Android | `flutter run` (sem parâmetro) |
   | Chrome | `flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:3000` |
   | Celular físico na mesma rede Wi-Fi | `flutter run --dart-define=API_BASE_URL=http://<IP-da-sua-máquina>:3000` |

4. **Rode o app**
   ```bash
   flutter run
   ```
   Com o backend já rodando (passo anterior), o cadastro e o login devem funcionar de ponta a ponta.

## Gerar o APK

Com o Flutter e o Android SDK instalados (`flutter doctor` sem erros no item Android):

```bash
cd 4-MVP/mvp/frontend
flutter build apk --release --dart-define=API_BASE_URL=http://<IP-da-sua-máquina>:3000
```

O arquivo sai em `frontend/build/app/outputs/flutter-apk/app-release.apk`. Para instalar no celular, copie o arquivo ou use `adb install -r app-release.apk`. Para gerar só para celulares atuais (arquivo menor, usa menos disco), acrescente `--target-platform android-arm64`.

Pontos de atenção:

- **O IP fica dentro do APK.** Se o IP da máquina do backend mudar (outra rede Wi-Fi), gere o APK de novo com o IP novo.
- **Celular e computador na mesma rede Wi-Fi**, e o Firewall do Windows precisa liberar a porta 3000 para o Node.js. Teste no navegador do celular: `http://<IP>:3000/` deve responder `{"status":"ok","app":"SlowDown API"}`.
- **Login com Google no APK:** o APK de release é assinado com a chave de debug da máquina que o gerou. O SHA-1 dessa chave precisa estar cadastrado no app Android do Firebase (Configurações do projeto → Seus apps → Impressões digitais). Para ver o SHA-1: `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android`.
- Precisa de espaço livre em disco (o Gradle baixa e gera centenas de MB). Erro "Espaço insuficiente no disco" = liberar espaço e repetir.

## Roteiro para a apresentação

1. Suba o MySQL e confira que a porta 3000 está livre (`netstat -ano | findstr :3000`). **Feche outros projetos que usem a porta 3000** (por exemplo, outro servidor Node); se necessário, mude `PORT` no `backend/.env` e use a mesma porta no `API_BASE_URL`.
2. No backend: `npm install` (só na primeira vez) e `npm start`. O terminal deve mostrar `Servidor SlowDown rodando na porta 3000`.
3. Mantenha esse terminal visível: sem SMTP configurado, **o código de verificação do cadastro aparece nele** (`[OTP] ... Código para ...: 123456`).
4. Instale o APK (ou rode `flutter run`) e faça o roteiro: cadastro → código → onboarding → Home; sair; entrar com e-mail/senha; entrar com Google; registrar humor; abrir o histórico; Premium; sons.
5. Para mostrar os dados no banco: `SELECT id, nome, email, plano FROM users;` e `SELECT * FROM registros_emocionais;`.

## Rodando os testes automatizados

```bash
cd 4-MVP/mvp/frontend
flutter test
```

Os testes cobrem os validadores de regras de negócio (e-mail, senha, BPM, registro emocional) e o comportamento de algumas telas (login, cadastro, monitoramento, registro emocional). Rodar um arquivo específico:
```bash
flutter test test/us16_validador_auth_test.dart
```

## Práticas de Engenharia de Software aplicadas

Como o MVP materializa, em código, o que foi especificado nas fases anteriores do projeto (TP1 a TP3).

### Padrão arquitetural MVC

A separação definida em [`2-projeto-e-arquitetura/1-padroes-arquiteturais.md`](../../2-projeto-e-arquitetura/1-padroes-arquiteturais.md) é observável na estrutura do backend:

| Camada | Onde está no código | Responsabilidade |
| :--- | :--- | :--- |
| **Model** | `backend/src/models/` | Único ponto que executa SQL e acessa o MySQL |
| **Controller** | `backend/src/controllers/` | Recebe a requisição, aplica regras e chama o Model |
| **View** | `frontend/lib/screens/` | Interface Flutter, sem regra de negócio nem SQL |

> Controllers não executam SQL diretamente: toda consulta passa pelo Model. Isso mantém o baixo acoplamento previsto na documentação e permite trocar o banco sem reescrever os controllers.

### Rastreabilidade C4 (Nível 3 → Código)

O diagrama de componentes do TP2 se traduz diretamente em arquivos:

| Componente (C4 Nível 3) | Implementação |
| :--- | :--- |
| Controlador de Login | `backend/src/controllers/authController.js` |
| Componente de Segurança | `backend/src/middlewares/authMiddleware.js` (valida o token do Firebase) |
| Acesso a Dados | `backend/src/models/userModel.js` |
| Configuração de Integração | `frontend/lib/src/services/api_config.dart` |

O mapeamento completo entre Histórias de Usuário e telas está em [`docs/rastreabilidade.md`](../docs/rastreabilidade.md).

### Estratégia de testes

Os testes seguem a pirâmide de testes, com base larga de testes de unidade e uma camada menor de testes de integração de interface:

| Nível | Arquivos | O que verifica |
| :--- | :--- | :--- |
| **Unidade** (base) | `us04_validador_bpm_test.dart`, `us06_validador_registro_emocional_test.dart`, `us16_validador_auth_test.dart` | Regras de negócio puras, isoladas da interface |
| **Integração/Widget** | `us04_monitor_screen_widget_test.dart`, `us06_emotional_record_screen_widget_test.dart`, `us16_register_screen_widget_test.dart` | Comunicação entre validadores e telas |

As regras de negócio foram isoladas em `frontend/lib/src/utils/` justamente para serem testáveis sem depender da interface gráfica — decisão que viabiliza a base da pirâmide.

Os casos de teste derivam da técnica de **Particionamento em Classes de Equivalência** (teste funcional / caixa preta), documentada em [`3-casos-de-teste/classes-equivalencia.md`](../../3-casos-de-teste/classes-equivalencia.md), com classes válidas e inválidas testadas individualmente para evitar mascaramento mútuo de defeitos.

> **Importante:** as mensagens de erro retornadas pelos validadores são o contrato verificado pelos testes. Ao alterar um texto de mensagem em `validador_auth.dart` (ou similar), o teste correspondente e a documentação de casos de teste precisam ser atualizados junto — caso contrário a especificação e a implementação divergem silenciosamente.

## Segurança: leia antes de subir para o GitHub

Durante a organização deste projeto, foi encontrada uma **chave privada real do Firebase Admin SDK commitada no repositório** (fora da pasta `backend/`, com um nome de arquivo ligeiramente diferente do padrão esperado). Isso dá acesso administrativo total ao projeto Firebase para qualquer pessoa com acesso ao repositório.

Se você ainda não fez isso:

1. No [Firebase Console](https://console.firebase.google.com) → Configurações do projeto → Contas de serviço, **revogue/exclua** a chave exposta e gere uma nova.
2. Remova o arquivo do **histórico** do Git (apagar num commit novo não é suficiente — ele continua acessível no histórico). Use [`git filter-repo`](https://github.com/newren/git-filter-repo) ou o [BFG Repo-Cleaner](https://rtyley.github.io/bfg-repo-cleaner/), depois `git push --force`.
3. Confira se o `.gitignore` da raiz do projeto e o de `backend/` cobrem o nome real do seu arquivo de credencial antes de adicioná-lo novamente.

## Erros comuns

| Sintoma | Causa provável | Solução |
| --- | --- | --- |
| O app não conecta, mas `http://localhost:3000` abre outra página | Outro programa usa a porta 3000 (o `localhost` pode apontar para ele, por IPv6) | Feche o outro programa ou troque a `PORT` do backend; teste com `http://127.0.0.1:3000/` |
| Login com Google falha com `ApiException: 10` | O SHA-1 da chave que assinou o app não está no Firebase | Cadastre o SHA-1 (ver "Gerar o APK") |
| `flutter build apk` termina com "Espaço insuficiente no disco" | Disco cheio | Libere espaço (cache do Gradle, emuladores antigos) e rode de novo |
| O código de verificação não chega por e-mail | SMTP não configurado no `.env` | Veja o código no terminal da API, ou preencha `SMTP_*` no `.env` |
| "Não foi possível conectar ao servidor" no app | Backend não está rodando, ou `baseUrl` errado | Confirme que `npm run dev` está ativo e que o `baseUrl` bate com o ambiente (tabela acima) |
| Erro de CORS no navegador | Não deveria acontecer — o backend libera todas as origens por padrão | Confirme que está batendo na porta certa (padrão `3000`) |
| `Cannot find module '../config/db'` ou erro parecido ao rodar o backend | Algum arquivo aponta para um módulo com nome diferente do real | Já corrigido nesta versão; se acontecer de novo, confira se o nome do `require(...)` bate com o arquivo em `src/config/` |
| App trava ao salvar um registro emocional sem selecionar emoji/cor | Bug já corrigido nesta versão (emoji e cor são opcionais, mas o código antigo exigia os dois) | Se estiver usando uma cópia antiga do projeto, atualize `emotional_record_screen.dart` |
| `flutter test` falha ao importar `registro_emocional_screen.dart` | Nome antigo de arquivo, já renomeado para `emotional_record_screen.dart` | Já corrigido nesta versão |

## O que falta fazer

Lista de continuação, em ordem sugerida de prioridade:

1. **Rotacionar a credencial do Firebase exposta** (ver seção de Segurança) — item de segurança, não de funcionalidade, mas é o mais urgente.
2. **Chatbot com IA real**: trocar o motor de respostas local por uma chamada a um endpoint do próprio backend (que guarda a chave de API em segredo e repassa para o provedor de IA escolhido).
3. **Integração de saúde (BPM/passos)**: o arquivo `frontend/lib/screens/health_service.dart` já contém a implementação, mas está **comentado/desativado**, pois depende do pacote `health` e de configuração nativa (Android: Health Connect + `FlutterFragmentActivity`; iOS: capability HealthKit). O passo a passo para ativar está no topo do próprio arquivo. Enquanto isso, o monitor usa BPM simulado.
4. **Cobrança real do Premium** (gateway de pagamento) e **notificações push** (Firebase Cloud Messaging).
5. **Registrar os apps web, iOS e macOS no projeto Firebase `slowdown-app-enga`** e rodar `flutterfire configure`; hoje só o app Android está registrado.
6. Relatório e comunidade com dados reais vindos da API.

---

<div align="center">
  <sub>Desenvolvido para a disciplina de Engenharia de Software  · ICET/UFAM</sub>
</div>
