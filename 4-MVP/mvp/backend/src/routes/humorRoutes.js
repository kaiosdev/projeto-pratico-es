const express = require('express');
const { registrarHumor, listarHumor, apagarHumor } = require('../controllers/humorController');
const verifyFirebaseToken = require('../middlewares/authMiddleware');

const router = express.Router();

// Registro emocional (US-06). Todas as rotas exigem o token do Firebase.
router.post('/', verifyFirebaseToken, registrarHumor);
router.get('/', verifyFirebaseToken, listarHumor);
router.delete('/', verifyFirebaseToken, apagarHumor);

module.exports = router;
