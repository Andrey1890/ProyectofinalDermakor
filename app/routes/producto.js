import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class ProductoRoute extends Route {
  @service catalog;

  async model(params) {
    return this.catalog.loadProductById(params.id);
  }

  setupController(controller, model) {
    super.setupController(controller, model);
    controller.qty = 1;
  }
}
