import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class ApplicationRoute extends Route {
  @service catalog;
  @service router;

  constructor() {
    super(...arguments);
    this.router.on('routeDidChange', () => {
      if (typeof window !== 'undefined') {
        window.scrollTo({ top: 0, behavior: 'auto' });
      }
    });
  }

  model() {
    // Dispara la precarga sin bloquear el primer render (mejor FCP/LCP)
    this.catalog.loadProducts();
    return null;
  }
}
