// src/services/emailService.js
// Envia o código de verificação por e-mail usando SMTP (nodemailer).
// Se SMTP_HOST não estiver no .env, o código é só mostrado no terminal
// da API — útil para desenvolver e apresentar sem configurar e-mail.

const nodemailer = require('nodemailer');

let transporter = null;
if (process.env.SMTP_HOST) {
  transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: Number(process.env.SMTP_PORT) || 587,
    secure: Number(process.env.SMTP_PORT) === 465, // 465 = SSL direto
    auth: { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS },
  });
}

async function enviarCodigoVerificacao(email, codigo, validadeMinutos) {
  if (!transporter) {
    console.log(`[OTP] SMTP não configurado. Código para ${email}: ${codigo}`);
    return;
  }

  await transporter.sendMail({
    from: process.env.SMTP_FROM || process.env.SMTP_USER,
    to: email,
    subject: 'SlowDown — seu código de verificação',
    text:
      `Seu código de verificação do SlowDown é ${codigo}.\n` +
      `Ele expira em ${validadeMinutos} minutos.\n\n` +
      'Se você não criou uma conta, ignore este e-mail.',
    html:
      `<p>Seu código de verificação do <b>SlowDown</b> é:</p>` +
      `<p style="font-size:28px;letter-spacing:6px"><b>${codigo}</b></p>` +
      `<p>Ele expira em ${validadeMinutos} minutos.</p>` +
      '<p>Se você não criou uma conta, ignore este e-mail.</p>',
  });
}

module.exports = { enviarCodigoVerificacao };
