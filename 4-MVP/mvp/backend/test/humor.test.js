// Testes de unidade da validação do registro emocional (RN07).
// Rodar com: npm test  (não precisa de banco nem Firebase)
const test = require('node:test');
const assert = require('node:assert');
const { validarRegistro } = require('../src/controllers/humorController');

const valido = { id: '1', escala: 5, emoji: ':)', cor_hex: '#FFD700', nota: 'ok', data: '2026-12-01T12:00:00Z' };

test('registro válido passa', () => assert.strictEqual(validarRegistro(valido), null));
test('emoji e cor são opcionais', () =>
  assert.strictEqual(validarRegistro({ ...valido, emoji: '', cor_hex: '' }), null));
test('escala 0 e 11 são rejeitadas', () => {
  assert.ok(validarRegistro({ ...valido, escala: 0 }));
  assert.ok(validarRegistro({ ...valido, escala: 11 }));
});
test('escala precisa ser inteira', () => assert.ok(validarRegistro({ ...valido, escala: 5.5 })));
test('nota com 501 caracteres é rejeitada', () =>
  assert.strictEqual(validarRegistro({ ...valido, nota: 'a'.repeat(501) }), 'A nota não pode ultrapassar 500 caracteres.'));
test('nota com 500 caracteres passa', () => assert.strictEqual(validarRegistro({ ...valido, nota: 'a'.repeat(500) }), null));
test('emoji fora do conjunto é rejeitado', () => assert.ok(validarRegistro({ ...valido, emoji: 'XD' })));
test('cor fora da paleta é rejeitada', () => assert.ok(validarRegistro({ ...valido, cor_hex: '#123456' })));
test('sem corpo não quebra', () => assert.ok(validarRegistro(undefined)));
