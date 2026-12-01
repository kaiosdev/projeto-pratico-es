# 📄 Documentação do Sistema — SlowDown

| Arquivo | Conteúdo |
| :--- | :--- |
| [`documentacao-slowdown-v2.1.pdf`](documentacao-slowdown-v2.1.pdf) | Documentação completa: introdução, requisitos, regras de negócio, diagramas UML, arquitetura, padrões de projeto e prototipação. |
| [`fonte/`](fonte) | Fonte do PDF (`documentacao-slowdown.html`) e o script que o gera (`gerar-pdf.py`). |
| [`diagramas/`](diagramas) | Código-fonte dos diagramas UML em PlantUML (`.puml`) e as imagens (`.png`) usadas no PDF. |

## Como regenerar o PDF

Edite `fonte/documentacao-slowdown.html` e rode, com Chrome ou Edge instalado:

```bash
cd 5-documentacao/fonte
python gerar-pdf.py        # cria ../documentacao-slowdown-v2.1.pdf
```

## Como regenerar um diagrama

```bash
java -jar plantuml.jar -tpng diagramas/seq2_login.puml
```

### Diagramas atualizados na versão 2.1

Os arquivos `.puml` abaixo foram atualizados para o software final (código de verificação por e-mail, registro emocional no MySQL, perfil e Premium pela API):

| Diagrama | Mudança |
| :--- | :--- |
| `seq1_cadastro` | Cadastro termina na abertura da tela de verificação; passo extra de reaproveitamento de conta pelo e-mail. |
| `seq6_otp_envio`, `seq7_otp_verificacao` (novos) | Envio e conferência do código: hash SHA-256, validade de 15 min, 5 tentativas, reenvio após 1 min. |
| `seq4_emocional` | Registro salvo no aparelho e enviado com `POST /humor`, com fila de pendentes. |
| `seq8_historico_emocional` (novo) | Histórico: sincronização com `GET /humor`, mescla com o aparelho e ícone de nuvem. |
| `cls1_backend` | Rotas, controllers, models e tabelas atuais (`/auth`, `/humor`, `/usuarios`). |
| `cls3_frontend_dominio`, `cls4_frontend_preferencias` | Notas e classes de API (Humor e Usuário). |
| `cls5_api_cliente` (novo) | Cliente HTTP, repositórios, sessão, lembrete diário e volume. |
| `arq_containers` | Tabelas do MySQL, servidor SMTP e recursos do dispositivo. |

> **Atenção:** as imagens `.png` desses diagramas, no estado atual do repositório, foram desenhadas por um script (Pillow) com o mesmo conteúdo dos `.puml`, porque o PlantUML não estava disponível no ambiente em que a v2.1 foi fechada. O conteúdo é o mesmo; ao rodar o PlantUML, apenas a disposição das caixas muda. Os demais diagramas (casos de uso, atividades, `seq2`, `seq3`, `seq5`, `cls2`, `nav`) continuam as imagens geradas pelo PlantUML na v2.0.

Sempre que uma mudança de código alterar uma regra, tela ou fluxo, atualize o diagrama e o PDF na mesma feature.
