import { module, test } from 'qunit';
import { setupTest } from 'dermakor-ember/tests/helpers';

function makeToken(payload) {
  const b64 = (obj) =>
    btoa(JSON.stringify(obj))
      .replace(/=/g, '')
      .replace(/\+/g, '-')
      .replace(/\//g, '_');
  return `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64(payload)}.sig`;
}

module('Unit | Service | auth', function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    localStorage.clear();
    sessionStorage.clear();
  });

  hooks.afterEach(function () {
    localStorage.clear();
    sessionStorage.clear();
  });

  test('hydrates valid JWT from sessionStorage and purges legacy localStorage', function (assert) {
    const validJwt = makeToken({
      id_usuario: 'U1',
      role: 'admin',
      exp: Math.floor(Date.now() / 1000) + 3600,
    });
    localStorage.setItem('dermakor_jwt_token', 'legacy-leak');
    sessionStorage.setItem('dermakor_jwt_token', validJwt);
    sessionStorage.setItem(
      'dermakor_usuario_sesion',
      JSON.stringify({ nombre: 'Admin Dermakor', role: 'admin' })
    );

    const auth = this.owner.lookup('service:auth');
    assert.true(auth.isAuthenticated);
    assert.true(auth.isAdmin);
    assert.strictEqual(localStorage.getItem('dermakor_jwt_token'), null);
  });

  test('rejects expired JWT and clears sensitive session keys on clearSession', function (assert) {
    const expiredJwt = makeToken({
      id_usuario: 'U2',
      role: 'user',
      exp: Math.floor(Date.now() / 1000) - 10,
    });
    sessionStorage.setItem('dermakor_jwt_token', expiredJwt);
    sessionStorage.setItem(
      'dermakor_usuario_sesion',
      JSON.stringify({ nombre: 'Cliente', role: 'user' })
    );
    sessionStorage.setItem('dermakor_checkout_cliente', '{"cedulaRuc":"1718293849"}');
    sessionStorage.setItem('dermakor_ultima_factura', '{"facNumero":"001"}');

    const auth = this.owner.lookup('service:auth');
    assert.false(auth.isAuthenticated);
    assert.strictEqual(sessionStorage.getItem('dermakor_checkout_cliente'), null);
    assert.strictEqual(sessionStorage.getItem('dermakor_ultima_factura'), null);
  });
});
