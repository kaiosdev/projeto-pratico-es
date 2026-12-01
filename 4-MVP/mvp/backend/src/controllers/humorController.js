// src/controllers/humorController.js
// Registro emocional diário (US-06) salvo no MySQL.
// Todas as rotas passam antes pelo verifyFirebaseToken, então req.user
// tem o uid do Firebase; aqui buscamos o id interno do usuário no MySQL.

const { buscarPorFirebaseUid } = require('../models/userModel');
const humorModel = require('../models/humorModel');

// Mesmos conjuntos usados no app (ValidadorRegistroEmocional) — RN07
const EMOJIS_VALIDOS = [':)', ':D', ':(', ':/', ':o', ':P', '<3', ';)', ':*'];
const CORES_VALIDAS = ['#FF0000', '#0000FF', '#FFD700', '#808080', '#800080', '#008000'];

// Valida o corpo da requisição. Devolve a mensagem de erro ou null.
function validarRegistro(corpo) {
  const { id, escala, emoji, cor_hex, nota, data } = corpo || {};
  if (!id || typeof id !== 'string' || id.length > 64) {
    return 'Identificador do registro inválido.';
  }
  if (!Number.isInteger(escala) || escala < 1 || escala > 10) {
    return 'A escala emocional deve ser um número entre 1 e 10.';
  }
  if (emoji && typeof emoji !== 'string') return 'Emoji inválido.';
  if (cor_hex && typeof cor_hex !== 'string') return 'Cor inválida.';
  if (nota && typeof nota !== 'string') return 'Nota inválida.';
  if (emoji && !EMOJIS_VALIDOS.includes(emoji)) {
    return 'Emoji inválido.';
  }
  if (cor_hex && !CORES_VALIDAS.includes(cor_hex.toUpperCase())) {
    return 'Cor inválida.';
  }
  if (nota && nota.length > 500) {
    return 'A nota não pode ultrapassar 500 caracteres.';
  }
  if (!data || isNaN(new Date(data).getTime())) {
    return 'Data do registro inválida.';
  }
  return null;
}

// Pega o usuário do MySQL a partir do token. Responde 404 se ele ainda
// não foi sincronizado (POST /auth/sync).
async function usuarioDaRequisicao(req, res) {
  const usuario = await buscarPorFirebaseUid(req.user.uid);
  if (!usuario) {
    res.status(404).json({ mensagem: 'Usuário não sincronizado. Faça login novamente.' });
    return null;
  }
  return usuario;
}

// POST /humor
const registrarHumor = async (req, res) => {
  try {
    const erro = validarRegistro(req.body);
    if (erro) return res.status(400).json({ mensagem: erro });

    const usuario = await usuarioDaRequisicao(req, res);
    if (!usuario) return;

    const { id, escala, emoji, label, cor_hex, nota, data } = req.body;
    await humorModel.criar({
      usuarioId: usuario.id,
      clientId: id,
      escala,
      emoji: emoji || '',
      label: (label || 'Registro').slice(0, 40),
      corHex: (cor_hex || '#808080').toUpperCase(),
      nota: nota || '',
      registradoEm: new Date(data),
    });

    return res.status(201).json({ mensagem: 'Registro emocional salvo com sucesso!' });
  } catch (error) {
    console.error('Erro ao registrar humor:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

// GET /humor
const listarHumor = async (req, res) => {
  try {
    const usuario = await usuarioDaRequisicao(req, res);
    if (!usuario) return;

    const linhas = await humorModel.listarPorUsuario(usuario.id);
    // Devolve no mesmo formato que o app usa (EmotionalEntry.toJson)
    const registros = linhas.map((r) => ({
      id: r.client_id,
      date: new Date(r.registrado_em).toISOString(),
      emoji: r.emoji,
      label: r.label,
      escala: r.escala,
      colorHex: r.cor_hex,
      nota: r.nota,
    }));

    return res.status(200).json({ registros });
  } catch (error) {
    console.error('Erro ao listar humor:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

// DELETE /humor
const apagarHumor = async (req, res) => {
  try {
    const usuario = await usuarioDaRequisicao(req, res);
    if (!usuario) return;

    const apagados = await humorModel.apagarTodos(usuario.id);
    return res.status(200).json({ mensagem: 'Histórico apagado.', apagados });
  } catch (error) {
    console.error('Erro ao apagar humor:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

module.exports = { registrarHumor, listarHumor, apagarHumor, validarRegistro };
