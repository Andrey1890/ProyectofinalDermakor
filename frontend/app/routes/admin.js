import Route from '@ember/routing/route';
import { service } from '@ember/service';

export default class AdminRoute extends Route {
  @service auth;

  beforeModel() {
    if (!this.auth.isAuthenticated) {
      this.auth.openModal('login', 'admin');
    }
  }
}
