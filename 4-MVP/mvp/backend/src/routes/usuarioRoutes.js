const express = require('express');
const { obterPerfil, alterarPlano } = require('../controllers/usuarioController');
const verifyFirebaseToken = require('../middlewares/authMiddleware');

const router = express.Router();

// Perfil e plano do usuário logado (RF26, RF27)
router.get('/me', verifyFirebaseToken, obterPerfil);
router.put('/me/plano', verifyFirebaseToken, alterarPlano);

module.exports = router;
