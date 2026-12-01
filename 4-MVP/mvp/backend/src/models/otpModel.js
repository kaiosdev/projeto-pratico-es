// src/models/otpModel.js
// Camada Model (MVC): acesso à tabela codigos_verificacao.
// Os prazos são calculados com NOW() do próprio MySQL, assim não há
// problema de fuso horário entre a API e o banco.

const pool = require('../config/database');

const VALIDADE_MINUTOS = 15; // RN04

// Salva (ou substitui) o código do e-mail, zerando as tentativas
async function salvar(email, codigoHash) {
  await pool.query(
    `INSERT INTO codigos_verificacao (email, codigo_hash, expira_em, tentativas, criado_em)
     VALUES (?, ?, NOW() + INTERVAL ${VALIDADE_MINUTOS} MINUTE, 0, NOW())
     ON DUPLICATE KEY UPDATE
       codigo_hash = VALUES(codigo_hash),
       expira_em = VALUES(expira_em),
       tentativas = 0,
       criado_em = NOW()`,
    [email, codigoHash]
  );
}

// Busca o código do e-mail e já informa se ainda está no prazo e
// se foi enviado há menos de 60 s (para limitar reenvios)
async function buscar(email) {
  const [linhas] = await pool.query(
    `SELECT codigo_hash, tentativas,
            expira_em > NOW() AS no_prazo,
            criado_em > NOW() - INTERVAL 60 SECOND AS enviado_recentemente
       FROM codigos_verificacao
      WHERE email = ?
      LIMIT 1`,
    [email]
  );
  return linhas[0];
}

async function registrarTentativaErrada(email) {
  await pool.query(
    'UPDATE codigos_verificacao SET tentativas = tentativas + 1 WHERE email = ?',
    [email]
  );
}

// Código usado com sucesso: não pode ser reutilizado
async function apagar(email) {
  await pool.query('DELETE FROM codigos_verificacao WHERE email = ?', [email]);
}

module.exports = { salvar, buscar, registrarTentativaErrada, apagar, VALIDADE_MINUTOS };
