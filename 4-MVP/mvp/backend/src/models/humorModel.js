// src/models/humorModel.js
// Camada Model (MVC): acesso à tabela registros_emocionais.

const pool = require('../config/database');

// Insere um registro. Se o mesmo client_id já existir para o usuário
// (reenvio do app), não duplica: só devolve sem erro.
async function criar({ usuarioId, clientId, escala, emoji, label, corHex, nota, registradoEm }) {
  await pool.query(
    `INSERT INTO registros_emocionais
       (usuario_id, client_id, escala, emoji, label, cor_hex, nota, registrado_em)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE id = id`,
    [usuarioId, clientId, escala, emoji, label, corHex, nota, registradoEm]
  );
}

// Lista os registros do usuário, do mais recente para o mais antigo
async function listarPorUsuario(usuarioId) {
  const [linhas] = await pool.query(
    `SELECT client_id, escala, emoji, label, cor_hex, nota, registrado_em
       FROM registros_emocionais
      WHERE usuario_id = ?
      ORDER BY registrado_em DESC`,
    [usuarioId]
  );
  return linhas;
}

// Apaga todos os registros do usuário (botão "limpar histórico")
async function apagarTodos(usuarioId) {
  const [resultado] = await pool.query(
    'DELETE FROM registros_emocionais WHERE usuario_id = ?',
    [usuarioId]
  );
  return resultado.affectedRows;
}

module.exports = { criar, listarPorUsuario, apagarTodos };
