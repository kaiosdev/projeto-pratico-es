const crypto = require('crypto');
const {
  buscarPorFirebaseUid, buscarPorId, buscarPorEmail, criar, atualizarFirebaseUid,
} = require('../models/userModel');
const otpModel = require('../models/otpModel');
const { enviarCodigoVerificacao } = require('../services/emailService');

const MAX_TENTATIVAS = 5;

const syncUser = async (req, res) => {
  try {
    const { uid, email } = req.user; // Dados extraídos e validados pelo middleware
    const nome = req.body?.nome || req.user.name || 'Usuário SlowDown';

    // 1. Login: usuário já sincronizado anteriormente
    const usuarioExistente = await buscarPorFirebaseUid(uid);
    if (usuarioExistente) {
      return res.status(200).json({
        mensagem: 'Usuário sincronizado.',
        usuario: usuarioExistente,
      });
    }

    // 2. Mesmo e-mail com outro uid (conta recriada no Firebase): reaproveita
    //    o cadastro em vez de dar erro de e-mail duplicado (UNIQUE).
    const mesmoEmail = email ? await buscarPorEmail(email) : null;
    if (mesmoEmail) {
      await atualizarFirebaseUid(mesmoEmail.id, uid);
      return res.status(200).json({
        mensagem: 'Usuário sincronizado.',
        usuario: await buscarPorId(mesmoEmail.id),
      });
    }

    // 3. Cadastro: primeira sincronização deste uid do Firebase
    const novoId = await criar({ firebaseUid: uid, nome, email });
    const novoUsuario = await buscarPorId(novoId);

    return res.status(201).json({
      mensagem: 'Usuário criado com sucesso!',
      usuario: novoUsuario,
    });

  } catch (error) {
    console.error('Erro ao sincronizar usuário:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor de banco de dados.' });
  }
};

function hashCodigo(codigo) {
  return crypto.createHash('sha256').update(String(codigo)).digest('hex');
}

// POST /auth/send-otp — gera um código de 6 dígitos e envia por e-mail.
// O e-mail vem do token do Firebase (não do corpo), então ninguém
// consegue pedir código para o e-mail de outra pessoa.
const sendOtp = async (req, res) => {
  try {
    const email = req.user.email;
    if (!email) return res.status(400).json({ mensagem: 'Conta sem e-mail.' });

    const atual = await otpModel.buscar(email);
    if (atual && atual.enviado_recentemente) {
      return res.status(429).json({ mensagem: 'Aguarde 1 minuto para pedir um novo código.' });
    }

    // randomInt usa gerador criptográfico (Math.random não é seguro)
    const codigo = crypto.randomInt(0, 1000000).toString().padStart(6, '0');
    await otpModel.salvar(email, hashCodigo(codigo));
    await enviarCodigoVerificacao(email, codigo, otpModel.VALIDADE_MINUTOS);

    return res.status(200).json({
      mensagem: 'Código enviado.',
      expiraEmSegundos: otpModel.VALIDADE_MINUTOS * 60,
    });
  } catch (error) {
    console.error('Erro ao enviar OTP:', error);
    return res.status(500).json({ mensagem: 'Não foi possível enviar o código. Tente novamente.' });
  }
};

// POST /auth/verify-otp — confere o código digitado (RN04)
const verifyOtp = async (req, res) => {
  try {
    const email = req.user.email;
    const codigo = String(req.body?.codigo || '').trim();

    if (!/^\d{6}$/.test(codigo)) {
      return res.status(400).json({ mensagem: 'O código deve ter 6 dígitos.' });
    }

    const registro = await otpModel.buscar(email);
    if (!registro) {
      return res.status(400).json({ mensagem: 'Nenhum código ativo. Solicite um novo código.' });
    }
    if (registro.tentativas >= MAX_TENTATIVAS) {
      return res.status(429).json({ mensagem: 'Muitas tentativas. Solicite um novo código.' });
    }
    if (!registro.no_prazo) {
      return res.status(400).json({ mensagem: 'Código expirado. Solicite um novo código.' });
    }

    const iguais = crypto.timingSafeEqual(
      Buffer.from(hashCodigo(codigo)),
      Buffer.from(registro.codigo_hash)
    );
    if (!iguais) {
      await otpModel.registrarTentativaErrada(email);
      return res.status(400).json({ mensagem: 'Código de verificação inválido.' });
    }

    await otpModel.apagar(email);
    return res.status(200).json({ mensagem: 'Código verificado com sucesso!' });
  } catch (error) {
    console.error('Erro na verificação de OTP:', error);
    return res.status(500).json({ mensagem: 'Erro interno no servidor.' });
  }
};

module.exports = { syncUser, sendOtp, verifyOtp };
