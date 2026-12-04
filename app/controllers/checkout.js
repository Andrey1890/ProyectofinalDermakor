import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { SHIPPING_OPTIONS } from 'dermakor-ember/services/cart';

export default class CheckoutController extends Controller {
  @service auth;
  @service cart;
  @service router;

  shippingOptions = SHIPPING_OPTIONS;

  @tracked nombre = '';
  @tracked cedulaRuc = '';
  @tracked correo = '';
  @tracked telefono = '';
  @tracked direccion = '';
  @tracked ciudad = '';
  @tracked provincia = '';
  @tracked codigoPostal = '170102';
  @tracked referencia = '';
  @tracked errorMsg = '';

  constructor() {
    super(...arguments);
    this.syncFromUser();
  }

  syncFromUser() {
    const src = this.cart.billingData || this.auth.user || {};
    this.nombre = src.nombre || '';
    this.cedulaRuc = src.cedulaRuc || '';
    this.correo = src.correo || src.email || '';
    this.telefono = src.telefono || '';
    this.direccion = src.direccion || '';
    this.ciudad = src.ciudad || 'Quito';
    this.provincia = src.provincia || 'Pichincha';
    this.codigoPostal = src.codigoPostal || '170102';
    this.referencia = src.referencia || '';
  }

  updateField = (field, event) => {
    this[field] = event.target.value;
  };

  selectShippingOption = (id) => {
    this.cart.selectShipping(id);
  };

  submitBilling = (event) => {
    event.preventDefault();
    this.errorMsg = '';
    if (
      !this.nombre.trim() ||
      !this.cedulaRuc.trim() ||
      !this.correo.trim() ||
      !this.telefono.trim() ||
      !this.direccion.trim() ||
      !this.ciudad.trim() ||
      !this.provincia.trim()
    ) {
      this.errorMsg = 'Completa todos los campos requeridos de facturación y entrega.';
      return;
    }

    this.cart.saveBillingData({
      nombre: this.nombre.trim(),
      cedulaRuc: this.cedulaRuc.trim(),
      correo: this.correo.trim().toLowerCase(),
      telefono: this.telefono.trim(),
      direccion: this.direccion.trim(),
      ciudad: this.ciudad.trim(),
      provincia: this.provincia.trim(),
      codigoPostal: this.codigoPostal.trim() || '170102',
      referencia: this.referencia.trim(),
    });

    this.router.transitionTo('pago');
  };
}
