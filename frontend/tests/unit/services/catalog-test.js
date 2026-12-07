import { module, test } from 'qunit';
import { setupTest } from 'dermakor-ember/tests/helpers';

module('Unit | Service | catalog', function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    sessionStorage.clear();
  });

  hooks.afterEach(function () {
    sessionStorage.clear();
  });

  test('writes, reads valid cache and respects 60s TTL expiration', function (assert) {
    const catalog = this.owner.lookup('service:catalog');
    const sample = [{ id: 'exoface-casa', nombre: 'ExoFace', precio: 74 }];

    catalog._writeSessionCache(sample);
    assert.deepEqual(catalog._readSessionCache(), sample);

    sessionStorage.setItem(
      'dermakor_ember_catalogo_cache_v1',
      JSON.stringify({ ts: Date.now() - 120000, data: sample })
    );
    assert.strictEqual(catalog._readSessionCache(), null);

    catalog.products = sample;
    catalog.invalidateCache();
    assert.deepEqual(catalog.products, []);
    assert.strictEqual(
      sessionStorage.getItem('dermakor_ember_catalogo_cache_v1'),
      null
    );
  });
});
