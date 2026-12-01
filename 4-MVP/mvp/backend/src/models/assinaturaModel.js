// src/models/assinaturaModel.js
// Camada Model (MVC): tabela assinaturas + coluna users.plano.

const pool = require('../config/database');

const DIAS = { mensal: 30, anual: 365 }; // RN12

// Assinatura do usuário; `ativa` vem do próprio MySQL (expira_em > NOW())
async function buscar(usuarioId) {
  const [linhas] = await pool.query(
    `SELECT tipo, assinado_em, expira_em, expira_em > NOW() AS ativa
       FROM assinaturas WHERE usuario_id = ? LIMIT 1`,
    [usuarioId]
  );
  return linhas[0];
}

// Assina (ou troca de plano): vale a partir de agora
async function assinar(usuarioId, tipo) {
  await pool.query(
    `INSERT INTO assinaturas (usuario_id, tipo, assinado_em, expira_em)
     VALUES (?, ?, NOW(), NOW() + INTERVAL ${DIAS[tipo]} DAY)
     ON DUPLICATE KEY UPDATE
       tipo = VALUES(tipo), assinado_em = VALUES(assinado_em), expira_em = VALUES(expira_em)`,
    [usuarioId, tipo]
  );
  await pool.query("UPDATE users SET plano = 'premium' WHERE id = ?", [usuarioId]);
}

// Cancela ou expira: o acesso Premium é removido (RN12)
async function cancelar(usuarioId) {
  await pool.query('DELETE FROM assinaturas WHERE usuario_id = ?', [usuarioId]);
  await pool.query("UPDATE users SET plano = 'padrao' WHERE id = ?", [usuarioId]);
}

module.exports = { buscar, assinar, cancelar, DIAS };
