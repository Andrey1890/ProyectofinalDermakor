import { module, test } from 'qunit';
import {
  assetUrl,
  buildWebpSrcset,
  decodeJwtPayload,
  detectCardBrand,
  formatCardCvv,
  formatCardExpiry,
  formatCardHolder,
  formatCardNumber,
  formatMoney,
  isJwtExpired,
  isValidEcuadorId,
  isValidExpiry,
  isValidLuhn,
  isValidPhone,
  miniWebpPath,
  sanitizeInput,
} from 'dermakor-ember/utils/dermakor';

function makeFakeJwt(payloadObj) {
  const b64 = (obj) =>
    btoa(JSON.stringify(obj))
      .replace(/=/g, '')
      .replace(/\+/g, '-')
      .replace(/\//g, '_');
  return `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64(payloadObj)}.sig`;
}

module('Unit | Utility | dermakor', function () {
  test('formatMoney formats numeric and invalid inputs safely', function (assert) {
    assert.strictEqual(formatMoney(74), '$74.00');
    assert.strictEqual(formatMoney('12.5'), '$12.50');
    assert.strictEqual(formatMoney(undefined), '$0.00');
  });

  test('isValidLuhn validates card numbers properly', function (assert) {
    assert.true(isValidLuhn('4242 4242 4242 4242'));
    assert.false(isValidLuhn('4242 4242 4242 4243'));
    assert.false(isValidLuhn('1234'));
  });

  test('isValidExpiry accepts future dates and rejects past/invalid ones', function (assert) {
    assert.true(isValidExpiry('12/30'));
    assert.false(isValidExpiry('01/20'));
    assert.false(isValidExpiry('13/29'));
    assert.false(isValidExpiry('abcd'));
  });

  test('isValidEcuadorId enforces 10-digit Cedula or 13-digit RUC format', function (assert) {
    assert.true(isValidEcuadorId('1718293849'));
    assert.true(isValidEcuadorId('1792464939001'));
    assert.false(isValidEcuadorId('1792464939000'));
    assert.false(isValidEcuadorId('12345'));
    assert.false(isValidEcuadorId('171829384A'));
  });

  test('isValidPhone validates 9 to 10 digit numbers', function (assert) {
    assert.true(isValidPhone('0996096996'));
    assert.true(isValidPhone('02 245 6789'));
    assert.false(isValidPhone('12345'));
  });

  test('sanitizeInput strips HTML angle brackets and control chars', function (assert) {
    assert.strictEqual(
      sanitizeInput('  <script>Maria</script>\n\t  '),
      'scriptMaria/script'
    );
    assert.strictEqual(sanitizeInput('Av. República E1-136'), 'Av. República E1-136');
  });

  test('decodeJwtPayload and isJwtExpired enforce valid exp claims', function (assert) {
    const futureSec = Math.floor(Date.now() / 1000) + 3600;
    const pastSec = Math.floor(Date.now() / 1000) - 60;

    const validToken = makeFakeJwt({ sub: 'u1', exp: futureSec, role: 'admin' });
    const expiredToken = makeFakeJwt({ sub: 'u1', exp: pastSec });
    const noExpToken = makeFakeJwt({ sub: 'u1' });

    assert.strictEqual(decodeJwtPayload(validToken).role, 'admin');
    assert.false(isJwtExpired(validToken));
    assert.true(isJwtExpired(expiredToken));
    assert.true(isJwtExpired(noExpToken), 'tokens without numeric exp are rejected');
    assert.true(isJwtExpired('malformed-token'));
  });

  test('asset helpers build responsive webp variants safely', function (assert) {
    assert.strictEqual(
      miniWebpPath('images/01_exoface.webp'),
      'images/01_exoface-400.webp'
    );
    assert.ok(
      buildWebpSrcset('images/01_exoface.webp').includes('01_exoface-400.webp 400w')
    );
    assert.ok(assetUrl('/images/hero_dermakor.webp').endsWith('images/hero_dermakor.webp'));
  });

  test('card formatting helpers strip letters/symbols and apply strict masks', function (assert) {
    assert.strictEqual(
      formatCardNumber('4532abc1488!@#0343xyz646799'),
      '4532 1488 0343 6467'
    );
    assert.strictEqual(formatCardExpiry('1a2b/2c8d'), '12/28');
    assert.strictEqual(formatCardExpiry('9'), '09');
    assert.strictEqual(formatCardCvv('12ab345'), '1234');
    assert.strictEqual(
      formatCardHolder('María123 Fernández!@#'),
      'María Fernández'
    );
    assert.strictEqual(detectCardBrand('4532 1488'), 'Visa');
    assert.strictEqual(detectCardBrand('5412 7500'), 'Mastercard');
    assert.strictEqual(detectCardBrand('3782 8224'), 'Amex');
  });
});
