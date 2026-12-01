// src/controllers/usuarioController.js
// Perfil do usuário logado e plano Premium (RF26, RF27).

const { buscarPorFirebaseUid, buscarPorId } = require('../models/userModel');
const assinaturaModel = require('../models/assinaturaModel');

// Monta a resposta { usuario, assinatura } já tratando assinatura vencida
async function montarPerfil(usuarioId) {
  let assinatura = await assinaturaModel.buscar(usuarioId);
  if (assinatura && !assinatura.ativa) {
    await assinaturaModel.cancelar(usuarioId); // venceu: volta para o padrão
    assinatura = null;
  }
  const usuario = await buscarPorId(usuarioId);
  return {
    usuario,
    assinatura: assinatura
      ? {
          tipo: assinatura.tipo,
          assinadoEm: new Date(assinatura.assinado_em).toISOString(),
          expiraEm: new Date(assinatura.expira_em).toISOString(),
        }
      : null,
  };
}

async function usuarioDaRequisicao(req, res) {
  const usuario = await buscarPorFirebaseUid(req.user.uid);
  if (!usuario) {
    res.status(404).json({ mensagem: 'Usuário não sincronizado. Faça login novamente.' });
    return null;
  }
  return usuario;
}

// GET /usuarios/me
const obterPerfil = async (req, res) => {
  try {
    const usuario = await usuarioDaRequisicao(req, res);
    if (!usuario) return;
    return res.status(200).json(await montarPerfil(usuario.id));
  } catch (error) {
    console.error('Erro ao buscar perfil:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

// PUT /usuarios/me/plano  { "plano": "mensal" | "anual" | "nenhum" }
const alterarPlano = async (req, res) => {
  try {
    const plano = req.body?.plano;
    if (!['mensal', 'anual', 'nenhum'].includes(plano)) {
      return res.status(400).json({ mensagem: 'Plano inválido. Use mensal, anual ou nenhum.' });
    }
    const usuario = await usuarioDaRequisicao(req, res);
    if (!usuario) return;

    if (plano === 'nenhum') {
      await assinaturaModel.cancelar(usuario.id);
    } else {
      await assinaturaModel.assinar(usuario.id, plano);
    }
    return res.status(200).json(await montarPerfil(usuario.id));
  } catch (error) {
    console.error('Erro ao alterar plano:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

module.exports = { obterPerfil, alterarPlano };
