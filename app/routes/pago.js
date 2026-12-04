import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class PagoRoute extends Route {
  @service auth;
  @service cart;
  @service router;

  beforeModel() {
    if (this.cart.isEmpty) {
      this.router.transitionTo('carrito');
      return;
    }
    if (!this.auth.isAuthenticated) {
      this.auth.openModal('login', 'pago');
      this.router.transitionTo('carrito');
    }
  }

  resetController(controller, isExiting) {
    super.resetController(controller, isExiting);
    if (isExiting) {
      controller.clearSensitiveFields();
    }
  }
}
