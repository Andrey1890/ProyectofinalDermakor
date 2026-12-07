import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { assetUrl, formatMoney, miniWebpPath } from 'dermakor-ember/utils/dermakor';

export default class CarritoController extends Controller {
  @service cart;
  @service auth;
  @service router;

  @tracked couponCode = '';
  @tracked couponFeedback = '';
  @tracked couponOk = false;

  updateCouponCode = (event) => {
    this.couponCode = event.target.value;
  };

  applyCoupon = async (event) => {
    event.preventDefault();
    this.couponFeedback = '';
    try {
      const cupon = await this.cart.applyCoupon(this.couponCode);
      if (cupon) {
        this.couponFeedback = `Cupón ${cupon.codigo} aplicado (${cupon.tipo === 'PORCENTAJE' ? `${cupon.valor}%` : formatMoney(cupon.valor)}).`;
        this.couponOk = true;
      } else {
        this.couponFeedback = 'Cupón removido.';
        this.couponOk = true;
      }
    } catch (err) {
      this.couponFeedback = err?.message || 'Cupón inválido o expirado.';
      this.couponOk = false;
    }
  };

  proceedToCheckout = () => {
    if (!this.auth.isAuthenticated) {
      this.auth.openModal('login', 'checkout');
      return;
    }
    this.router.transitionTo('checkout');
  };

  imgForItem(item) {
    return assetUrl(miniWebpPath(item?.imagen));
  }
}
