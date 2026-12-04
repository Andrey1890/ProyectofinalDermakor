import EmberRouter from '@embroider/router';
import config from 'dermakor-ember/config/environment';

export default class Router extends EmberRouter {
  location = config.locationType;
  rootURL = config.rootURL;
}

Router.map(function () {
  this.route('catalogo');
  this.route('uso-en-casa');
  this.route('profesional');
  this.route('producto', { path: '/producto/:id' });
  this.route('carrito');
  this.route('checkout');
  this.route('pago');
  this.route('factura');
  this.route('ayuda');
  this.route('admin');
  this.route('not-found', { path: '/*path' });
});
