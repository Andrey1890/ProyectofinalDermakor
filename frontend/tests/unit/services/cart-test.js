import { module, test } from 'qunit';
import { setupTest } from 'dermakor-ember/tests/helpers';

module('Unit | Service | cart', function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    localStorage.clear();
    sessionStorage.clear();
  });

  hooks.afterEach(function () {
    localStorage.clear();
    sessionStorage.clear();
  });

  test('adds products, enforces stock cap, supports undo and calculates IVA/total', function (assert) {
    const cart = this.owner.lookup('service:cart');
    const prod = {
      id: 'exoface-casa',
      nombre: 'ExoFace',
      precio: 50,
      stock: 3,
      imagen: 'images/01_exoface.webp',
    };

    assert.true(cart.addProduct(prod, 2));
    assert.strictEqual(cart.totalItems, 2);
    assert.strictEqual(cart.subtotal, 100);
    assert.strictEqual(cart.iva, 15);
    assert.strictEqual(cart.shippingCost, 3.75);
    assert.strictEqual(cart.total, 118.75);

    assert.false(cart.addProduct(prod, 2), 'exceeding stock limit is blocked');
    assert.strictEqual(cart.totalItems, 2);

    cart.undoLastAdd();
    assert.true(cart.isEmpty);
    assert.strictEqual(cart.shippingCost, 0);
  });

  test('updates quantities, applies coupons, and switches shipping method', function (assert) {
    const cart = this.owner.lookup('service:cart');
    cart.addProduct({
      id: 'aquapiel',
      nombre: 'Aqua piel 3AH',
      precio: 40,
      stock: 5,
    });

    cart.updateQuantity('aquapiel', 1);
    assert.strictEqual(cart.totalItems, 2);
    assert.strictEqual(cart.subtotal, 80);

    cart.cupon = { codigo: 'DERMA10', tipo: 'PORCENTAJE', valor: 10 };
    assert.strictEqual(cart.discountAmount, 8);
    assert.strictEqual(cart.netBase, 72);
    assert.strictEqual(cart.iva, 10.8);

    cart.selectShipping('retiro_oficina');
    assert.strictEqual(cart.shippingCost, 0);
    assert.strictEqual(cart.total, 82.8);

    cart.removeItem('aquapiel');
    assert.true(cart.isEmpty);
  });
});
