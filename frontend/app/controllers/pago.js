import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import {
  detectCardBrand,
  formatCardCvv,
  formatCardExpiry,
  formatCardHolder,
  formatCardNumber,
  isValidExpiry,
  isValidLuhn,
} from 'dermakor-ember/utils/dermakor';

const NAV_KEYS = new Set([
  'Backspace',
  'Delete',
  'Tab',
  'ArrowLeft',
  'ArrowRight',
  'ArrowUp',
  'ArrowDown',
  'Home',
  'End',
  'Enter',
]);

export default class PagoController extends Controller {
  @service auth;
  @service cart;
  @service router;

  @tracked titular = '';
  @tracked numeroTarjeta = '';
  @tracked expiracion = '';
  @tracked cvv = '';
  @tracked isProcessing = false;
  @tracked errorMsg = '';
  @tracked fieldErrors = {};

  get cardBrand() {
    return detectCardBrand(this.numeroTarjeta);
  }

  handleNumericKeydown = (event) => {
    if (event.ctrlKey || event.metaKey || event.altKey) {
      return;
    }
    if (NAV_KEYS.has(event.key) || /^\d$/.test(event.key)) {
      return;
    }
    event.preventDefault();
  };

  updateField = (field, event) => {
    const raw = event.target.value;
    let cleaned = raw;

    if (field === 'titular') {
      cleaned = formatCardHolder(raw);
    } else if (field === 'numeroTarjeta') {
      cleaned = formatCardNumber(raw);
    } else if (field === 'expiracion') {
      cleaned = formatCardExpiry(raw);
    } else if (field === 'cvv') {
      cleaned = formatCardCvv(raw);
    }

    if (event.target.value !== cleaned) {
      event.target.value = cleaned;
    }
    this[field] = cleaned;

    if (this.fieldErrors[field]) {
      this.fieldErrors = { ...this.fieldErrors, [field]: '' };
    }
  };

  submitPayment = async (event) => {
    event.preventDefault();
    this.errorMsg = '';
    const errors = {};

    if (this.titular.trim().length < 4) {
      errors.titular = 'Ingresa el nombre completo del titular (solo letras).';
    }
    if (!isValidLuhn(this.numeroTarjeta)) {
      errors.numeroTarjeta =
        'Ingresa un número de tarjeta válido de 13 a 19 dígitos.';
    }
    if (!isValidExpiry(this.expiracion)) {
      errors.expiracion = 'Fecha inválida o expirada. Usa formato MM/AA vigente.';
    }
    if (!/^\d{3,4}$/.test(this.cvv.trim())) {
      errors.cvv = 'El código CVV debe tener 3 o 4 dígitos numéricos.';
    }

    this.fieldErrors = errors;
    const firstErr = Object.values(errors).find(Boolean);
    if (firstErr) {
      this.errorMsg = firstErr;
      return;
    }

    this.isProcessing = true;
    try {
      await this.cart.submitOrder();
      // Nunca retener datos de tarjeta tras procesar
      this.clearSensitiveFields();
      this.router.transitionTo('factura');
    } catch (err) {
      this.errorMsg =
        err?.message || 'Error al confirmar el pedido en el servidor.';
    } finally {
      this.isProcessing = false;
    }
  };

  clearSensitiveFields() {
    this.titular = '';
    this.numeroTarjeta = '';
    this.cvv = '';
    this.expiracion = '';
    this.errorMsg = '';
    this.fieldErrors = {};
  }

  willDestroy() {
    super.willDestroy();
    this.clearSensitiveFields();
  }
}
