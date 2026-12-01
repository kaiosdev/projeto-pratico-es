-- database.sql
-- Script de criação do banco de dados e das tabelas.
-- A autenticação (senha, login social) é responsabilidade do Firebase Auth.
-- O MySQL aqui guarda apenas os dados do app vinculados ao usuário do Firebase.
-- Pode ser executado de novo sem perder dados (todas as tabelas usam IF NOT EXISTS).

CREATE DATABASE IF NOT EXISTS slowdown_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE slowdown_db;

-- Tabela de usuários (US-16: criar conta e fazer login via Firebase)
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  firebase_uid VARCHAR(128) NOT NULL UNIQUE, -- identificador único que o Firebase gera para cada usuário
  nome VARCHAR(120) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  plano ENUM('padrao', 'premium') NOT NULL DEFAULT 'padrao',
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Registros emocionais (US-06). O app continua salvando no aparelho
-- (funciona offline) e envia cada registro para cá quando há conexão.
-- client_id é o id gerado no app: evita duplicar o mesmo registro se ele
-- for reenviado.
CREATE TABLE IF NOT EXISTS registros_emocionais (
  id INT AUTO_INCREMENT PRIMARY KEY,
  usuario_id INT NOT NULL,
  client_id VARCHAR(64) NOT NULL,
  escala TINYINT NOT NULL,                 -- 1 a 10 (RN07)
  emoji VARCHAR(8) NOT NULL DEFAULT '',
  label VARCHAR(40) NOT NULL DEFAULT 'Registro',
  cor_hex CHAR(7) NOT NULL DEFAULT '#808080',
  nota VARCHAR(500) NOT NULL DEFAULT '',
  registrado_em DATETIME NOT NULL,         -- momento do registro no aparelho
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_usuario_client (usuario_id, client_id),
  CONSTRAINT fk_registro_usuario FOREIGN KEY (usuario_id)
    REFERENCES users(id) ON DELETE CASCADE
);

-- Códigos de verificação de e-mail (US-16 / RN04).
-- Guarda só o hash SHA-256 do código, nunca o código em texto puro.
CREATE TABLE IF NOT EXISTS codigos_verificacao (
  email VARCHAR(150) PRIMARY KEY,
  codigo_hash CHAR(64) NOT NULL,
  expira_em DATETIME NOT NULL,             -- 15 minutos após o envio
  tentativas TINYINT NOT NULL DEFAULT 0,   -- bloqueia após 5 tentativas erradas
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Assinatura Premium (US-17 / RN12): mensal = 30 dias, anual = 365 dias.
-- users.plano guarda o resumo ('padrao' ou 'premium'); aqui ficam as datas.
-- Não há cobrança real no MVP (sem gateway de pagamento).
CREATE TABLE IF NOT EXISTS assinaturas (
  usuario_id INT PRIMARY KEY,
  tipo ENUM('mensal', 'anual') NOT NULL,
  assinado_em DATETIME NOT NULL,
  expira_em DATETIME NOT NULL,
  CONSTRAINT fk_assinatura_usuario FOREIGN KEY (usuario_id)
    REFERENCES users(id) ON DELETE CASCADE
);
