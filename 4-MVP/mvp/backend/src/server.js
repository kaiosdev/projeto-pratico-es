require('dotenv').config();
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const humorRoutes = require('./routes/humorRoutes');
const usuarioRoutes = require('./routes/usuarioRoutes');

const app = express();

app.use(cors());
app.use(express.json());

// Rota simples para testar se a API está no ar (navegador ou Postman)
app.get('/', (req, res) => res.json({ status: 'ok', app: 'SlowDown API' }));

app.use('/auth', authRoutes);
app.use('/humor', humorRoutes);
app.use('/usuarios', usuarioRoutes);

// Rota inexistente: responde em JSON (o app espera sempre JSON)
app.use((req, res) => res.status(404).json({ mensagem: 'Rota não encontrada.' }));

// JSON mal formado no corpo da requisição ou erro não tratado
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ mensagem: 'JSON inválido.' });
  }
  console.error('Erro não tratado:', err);
  return res.status(500).json({ mensagem: 'Erro interno no servidor.' });
});

const PORT = process.env.PORT || 3000;

// Escuta em 0.0.0.0 (não apenas localhost) para aceitar conexões do
// emulador Android, de dispositivos físicos na mesma rede, etc.
if (require.main === module) {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Servidor SlowDown rodando na porta ${PORT}`);
  });
}

module.exports = app; // exportado para os testes
