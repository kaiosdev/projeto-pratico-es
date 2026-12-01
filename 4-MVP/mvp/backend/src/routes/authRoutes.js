const express = require('express');
const { syncUser, sendOtp, verifyOtp } = require('../controllers/authController');
const verifyFirebaseToken = require('../middlewares/authMiddleware');

const router = express.Router();

// 1. Sincronização (US-16): cria o usuário no MySQL no primeiro acesso
router.post('/sync', verifyFirebaseToken, syncUser);

// 2. Código de verificação (US-16 / RN04)
// Protegidas pelo token: logo após o cadastro o usuário já está logado no
// Firebase, e o e-mail usado é sempre o do token.
router.post('/send-otp', verifyFirebaseToken, sendOtp);
router.post('/verify-otp', verifyFirebaseToken, verifyOtp);

module.exports = router;
