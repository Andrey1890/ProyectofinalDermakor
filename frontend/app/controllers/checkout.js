import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { SHIPPING_OPTIONS } from 'dermakor-ember/services/cart';
import {
  isValidEcuadorId,
  isValidPhone,
  sanitizeInput,
} from 'dermakor-ember/utils/dermakor';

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
    const nombre = sanitizeInput(this.nombre);
    const cedulaRuc = sanitizeInput(this.cedulaRuc);
    const correo = sanitizeInput(this.correo).toLowerCase();
    const telefono = sanitizeInput(this.telefono);
    const direccion = sanitizeInput(this.direccion);
    const ciudad = sanitizeInput(this.ciudad);
    const provincia = sanitizeInput(this.provincia);
    const codigoPostal = sanitizeInput(this.codigoPostal) || '170102';
    const referencia = sanitizeInput(this.referencia);

    if (
      !nombre ||
      !cedulaRuc ||
      !correo ||
      !telefono ||
      !direccion ||
      !ciudad ||
      !provincia
    ) {
      this.errorMsg =
        'Completa todos los campos requeridos de facturación y entrega.';
      return;
    }

    if (!isValidEcuadorId(cedulaRuc)) {
      this.errorMsg =
        'Ingresa una Cédula (10 dígitos) o R.U.C. (13 dígitos) válido.';
      return;
    }

    if (!isValidPhone(telefono)) {
      this.errorMsg = 'Ingresa un teléfono de contacto válido (9 o 10 dígitos).';
      return;
    }

    this.cart.saveBillingData({
      nombre,
      cedulaRuc,
      correo,
      telefono,
      direccion,
      ciudad,
      provincia,
      codigoPostal,
      referencia,
    });

    this.router.transitionTo('pago');
  };
}
