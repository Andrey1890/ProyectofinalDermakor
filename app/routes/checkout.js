import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class CheckoutRoute extends Route {
  @service auth;
  @service cart;
  @service router;

  beforeModel() {
    if (this.cart.isEmpty) {
      this.router.transitionTo('carrito');
      return;
    }
    if (!this.auth.isAuthenticated) {
      this.auth.openModal('login', 'checkout');
      this.router.transitionTo('carrito');
    }
  }

  setupController(controller, model) {
    super.setupController(controller, model);
    controller.syncFromUser();
  }
}
