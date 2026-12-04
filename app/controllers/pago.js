import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { isValidExpiry, isValidLuhn } from 'dermakor-ember/utils/dermakor';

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

  updateField = (field, event) => {
    this[field] = event.target.value;
  };

  submitPayment = async (event) => {
    event.preventDefault();
    this.errorMsg = '';

    if (this.titular.trim().length < 4) {
      this.errorMsg = 'Ingresa el nombre completo del titular de la tarjeta.';
      return;
    }
    if (!isValidLuhn(this.numeroTarjeta)) {
      this.errorMsg = 'El número de tarjeta ingresado no es válido.';
      return;
    }
    if (!isValidExpiry(this.expiracion)) {
      this.errorMsg = 'Ingresa una fecha de caducidad vigente en formato MM/AA.';
      return;
    }
    if (!/^\d{3,4}$/.test(this.cvv.trim())) {
      this.errorMsg = 'El código CVV debe tener 3 o 4 dígitos.';
      return;
    }

    this.isProcessing = true;
    try {
      await this.cart.submitOrder();
      // Nunca retener datos de tarjeta tras procesar
      this.numeroTarjeta = '';
      this.cvv = '';
      this.expiracion = '';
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
  }

  willDestroy() {
    super.willDestroy();
    this.clearSensitiveFields();
  }
}
