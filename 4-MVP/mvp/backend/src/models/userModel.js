// src/models/userModel.js
// Camada Model (MVC): só fala com o banco de dados. Não tem regra de negócio aqui.

const pool = require('../config/database');

// Busca um usuário pelo uid do Firebase (usado em quase toda rota protegida)
async function buscarPorFirebaseUid(firebaseUid) {
  const [linhas] = await pool.query(
    'SELECT * FROM users WHERE firebase_uid = ? LIMIT 1',
    [firebaseUid]
  );
  return linhas[0]; // undefined se não encontrar
}

// Busca um usuário pelo id interno do MySQL
async function buscarPorId(id) {
  const [linhas] = await pool.query(
    'SELECT id, firebase_uid, nome, email, plano, criado_em FROM users WHERE id = ? LIMIT 1',
    [id]
  );
  return linhas[0];
}

// Cria um novo usuário vinculado a um uid do Firebase
async function criar({ firebaseUid, nome, email }) {
  const [resultado] = await pool.query(
    'INSERT INTO users (firebase_uid, nome, email) VALUES (?, ?, ?)',
    [firebaseUid, nome, email]
  );
  return resultado.insertId;
}

// Busca um usuário pelo e-mail
async function buscarPorEmail(email) {
  const [linhas] = await pool.query(
    'SELECT id FROM users WHERE email = ? LIMIT 1',
    [email]
  );
  return linhas[0];
}

// Vincula um usuário já existente a um novo uid do Firebase
// (ex.: a conta foi apagada no Firebase e criada de novo com o mesmo e-mail)
async function atualizarFirebaseUid(id, firebaseUid) {
  await pool.query('UPDATE users SET firebase_uid = ? WHERE id = ?', [firebaseUid, id]);
}

module.exports = { buscarPorFirebaseUid, buscarPorId, buscarPorEmail, criar, atualizarFirebaseUid };
