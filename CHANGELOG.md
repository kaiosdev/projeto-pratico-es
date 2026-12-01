# Changelog — SlowDown

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e [SemVer](https://semver.org/lang/pt-BR/).

## [1.1.0] — 2026-12-01

### Adicionado
- Registro emocional salvo no MySQL: tabela `registros_emocionais` e rotas `POST/GET/DELETE /humor`. O app continua salvando no aparelho (offline) e sincroniza quando há conexão.
- Código de verificação real: `POST /auth/send-otp` gera código aleatório de 6 dígitos (15 min, só o hash é salvo), enviado por e-mail via SMTP; `verify-otp` bloqueia após 5 erros e limita reenvio a 1 por minuto.
- Sons ambiente e sleepcasts com áudio real (pacote `audioplayers`, arquivos em `assets/sons/` gerados por `tool/gerar_sons.py`).
- Testes de unidade do backend (`npm test`).
- Histórico emocional mostra um ícone de nuvem em cada registro (verde = no servidor, laranja = só no celular), aviso com os pendentes e "puxar para atualizar" para sincronizar na hora.
- Controle de volume nos players de sons ambiente e de sleepcast; o app lembra o último volume.
- Perfil com os dados do usuário logado (nome, e-mail, foto do Google, apelido, objetivo, data de cadastro) via `GET /usuarios/me`; "Editar perfil" reabre a configuração de apelido e objetivo.
- Premium salvo no MySQL (tabela `assinaturas`, `PUT /usuarios/me/plano`); assinatura vencida volta para o plano padrão.
- Lembrete diário real com `flutter_local_notifications`: permissão do sistema, horário escolhido, texto conforme as categorias e botão "Testar notificação agora".
- Testes de unidade de pet e gamificação (RN09–RN11, 25 casos) e do lembrete (RN14, 8 casos).

### Corrigido
- Token do Firebase expirava após 1 hora e a API passava a responder 401: o cliente HTTP agora usa sempre o token atualizado.
- `setState()` chamado depois de sair da tela (erro em várias telas ao voltar antes de carregar).
- Sair do app agora também sai da conta Google e remove do aparelho os registros do usuário.
- `POST /auth/sync` sem corpo derrubava a rota (Express 5); conta recriada no Firebase com o mesmo e-mail dava erro 500.
- Mensagem de erro do cadastro aparecia com o prefixo "Exception:".
- Player de sleepcast continuava contando após o fim e não reiniciava.
- Perfil mostrava sempre um usuário fixo ("Ken Takakura").
- Aviso de cancelamento do Premium dizia que os benefícios continuavam, contrariando a RN12.

## [1.0.0] — 2026-11-12
Entrega final do MVP (TP4).

### Adicionado
- Acesso pelo Menu às telas de Missões, Jogos e Offline.
- Onboarding guiado exibido no primeiro acesso após a verificação do código.
- Documentação do sistema v2.0 (`5-documentacao/`), com diagramas UML em PlantUML.
- Guia de contribuição (Git Flow e commits semânticos) e modelo de Pull Request.

### Corrigido
- Botão "Sair" agora encerra a sessão do Firebase, apaga o token local e volta ao login.

### Alterado
- Monitor de BPM passa a usar o `ValidadorBpm` para classificar a leitura (60–100 BPM = normal).
- `.gitignore` da raiz passa a ignorar dependências e artefatos de build.
