import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import trapFocus from 'dermakor-ember/modifiers/trap-focus';

function isEq(a, b) {
  return a === b;
}

export default class AuthModal extends Component {
  @service auth;

  @tracked loginCorreo = '';
  @tracked loginClave = '';

  @tracked regNombre = '';
  @tracked regCedula = '';
  @tracked regCorreo = '';
  @tracked regTelefono = '';
  @tracked regDireccion = '';
  @tracked regCiudad = '';
  @tracked regProvincia = '';
  @tracked regCodigoPostal = '';
  @tracked regReferencia = '';
  @tracked regClave = '';

  @tracked isSubmitting = false;

  get isLoginTab() {
    return this.auth.activeTab === 'login';
  }

  get isRegisterTab() {
    return this.auth.activeTab === 'registro';
  }

  updateField = (fieldName, event) => {
    this[fieldName] = event.target.value;
  };

  closeModal = () => {
    this.auth.closeModal();
  };

  submitLogin = async (event) => {
    event.preventDefault();
    if (!this.loginCorreo.trim() || !this.loginClave.trim()) {
      this.auth.modalFeedback = 'Por favor completa tu correo y contraseña.';
      this.auth.modalFeedbackOk = false;
      return;
    }
    this.isSubmitting = true;
    try {
      await this.auth.login(this.loginCorreo, this.loginClave);
      this.loginClave = '';
    } catch (err) {
      this.auth.modalFeedback = err?.message || 'Credenciales incorrectas.';
      this.auth.modalFeedbackOk = false;
    } finally {
      this.isSubmitting = false;
    }
  };

  submitRegister = async (event) => {
    event.preventDefault();
    if (
      !this.regNombre.trim() ||
      !this.regCedula.trim() ||
      !this.regCorreo.trim() ||
      !this.regTelefono.trim() ||
      !this.regDireccion.trim() ||
      !this.regCiudad.trim() ||
      !this.regProvincia.trim() ||
      !this.regClave.trim()
    ) {
      this.auth.modalFeedback =
        'Por favor completa todos los campos obligatorios marcados con *.';
      this.auth.modalFeedbackOk = false;
      return;
    }

    if (this.regClave.trim().length < 6) {
      this.auth.modalFeedback =
        'La contraseña debe tener al menos 6 caracteres.';
      this.auth.modalFeedbackOk = false;
      return;
    }

    this.isSubmitting = true;
    try {
      await this.auth.register({
        nombre: this.regNombre.trim(),
        cedulaRuc: this.regCedula.trim(),
        correo: this.regCorreo.trim().toLowerCase(),
        telefono: this.regTelefono.trim(),
        direccion: this.regDireccion.trim(),
        ciudad: this.regCiudad.trim(),
        provincia: this.regProvincia.trim(),
        codigoPostal: this.regCodigoPostal.trim() || '170102',
        referencia: this.regReferencia.trim(),
        clave: this.regClave.trim(),
      });
      this.regClave = '';
    } catch (err) {
      this.auth.modalFeedback =
        err?.message || 'Error al registrar tu cuenta.';
      this.auth.modalFeedbackOk = false;
    } finally {
      this.isSubmitting = false;
    }
  };

  <template>
    {{#if this.auth.isModalOpen}}
      <div
        id="modal-autenticacion"
        class="modal-overlay abierto"
        role="dialog"
        aria-modal="true"
        aria-labelledby="modal-auth-titulo"
        {{trapFocus onClose=this.closeModal}}
      >
        <div class="modal-contenedor u-s-755086">
          <button
            type="button"
            class="modal-cerrar-btn"
            aria-label="Cerrar modal de acceso"
            {{on "click" this.closeModal}}
          >
            ×
          </button>

          <h2 class="u-s-22e434"
            id="modal-auth-titulo"
          >
            Acceso de Clientes y Facturación
          </h2>
          <p class="u-s-aca96e">
            Para emitir tu factura electrónica y registrar tu envío formal, por favor
            inicia sesión o crea tu cuenta.
          </p>

          <div class="modal-auth-tabs" role="tablist" aria-label="Opciones de acceso">
            <button
              type="button"
              id="tab-auth-login"
              class="tab-auth-btn {{if this.isLoginTab 'activo'}}"
              role="tab"
              aria-selected={{if this.isLoginTab "true" "false"}}
              {{on "click" (fn this.auth.switchTab "login")}}
            >
              Iniciar Sesión
            </button>
            <button
              type="button"
              id="tab-auth-registro"
              class="tab-auth-btn {{if this.isRegisterTab 'activo'}}"
              role="tab"
              aria-selected={{if this.isRegisterTab "true" "false"}}
              {{on "click" (fn this.auth.switchTab "registro")}}
            >
              Crear Cuenta (Facturación)
            </button>
          </div>

          {{#if this.auth.modalFeedback}}
            <div
              class="alerta-mensaje {{if (isEq this.auth.modalFeedbackOk true) 'alerta-exito' 'alerta-error'}}"
              role="alert"
              aria-live="assertive"
            >
              {{this.auth.modalFeedback}}
            </div>
          {{/if}}

          {{#if this.isLoginTab}}
            <form id="form-auth-login" {{on "submit" this.submitLogin}}>
              <div class="campo-grupo">
                <label class="campo-etiqueta" for="login-correo">Correo electrónico *</label>
                <input
                  type="email"
                  id="login-correo"
                  class="campo-control"
                  autocomplete="email"
                  value={{this.loginCorreo}}
                  placeholder="tu@correo.com"
                  required
                  {{on "input" (fn this.updateField "loginCorreo")}}
                />
              </div>
              <div class="campo-grupo">
                <label class="campo-etiqueta" for="login-clave">Contraseña *</label>
                <input
                  type="password"
                  id="login-clave"
                  class="campo-control"
                  autocomplete="current-password"
                  value={{this.loginClave}}
                  placeholder="••••••••"
                  required
                  {{on "input" (fn this.updateField "loginClave")}}
                />
              </div>
              <button
                type="submit"
                class="boton-primario u-s-9dd5f1"
                disabled={{this.isSubmitting}}
              >
                {{if this.isSubmitting "Verificando..." "Entrar"}}
              </button>
            </form>
          {{else}}
            <form id="form-auth-registro" {{on "submit" this.submitRegister}}>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-nombre">Nombre y Apellido *</label>
                  <input
                    type="text"
                    id="reg-nombre"
                    class="campo-control"
                    value={{this.regNombre}}
                    placeholder="María Fernández"
                    required
                    {{on "input" (fn this.updateField "regNombre")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-cedula">C.I. o R.U.C. *</label>
                  <input
                    type="text"
                    id="reg-cedula"
                    class="campo-control"
                    value={{this.regCedula}}
                    placeholder="1718293849"
                    maxlength="13"
                    required
                    {{on "input" (fn this.updateField "regCedula")}}
                  />
                </div>
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-correo">Correo electrónico *</label>
                  <input
                    type="email"
                    id="reg-correo"
                    class="campo-control"
                    autocomplete="email"
                    value={{this.regCorreo}}
                    placeholder="maria@correo.com"
                    required
                    {{on "input" (fn this.updateField "regCorreo")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-telefono">Teléfono celular *</label>
                  <input
                    type="tel"
                    id="reg-telefono"
                    class="campo-control"
                    value={{this.regTelefono}}
                    placeholder="0996096996"
                    maxlength="10"
                    required
                    {{on "input" (fn this.updateField "regTelefono")}}
                  />
                </div>
              </div>

              <div class="campo-grupo">
                <label class="campo-etiqueta" for="reg-direccion">Dirección completa de entrega *</label>
                <input
                  type="text"
                  id="reg-direccion"
                  class="campo-control"
                  value={{this.regDireccion}}
                  placeholder="Av. República E1-136 y Atahualpa"
                  required
                  {{on "input" (fn this.updateField "regDireccion")}}
                />
              </div>

              <div class="fila-formulario tres">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-ciudad">Ciudad *</label>
                  <input
                    type="text"
                    id="reg-ciudad"
                    class="campo-control"
                    value={{this.regCiudad}}
                    placeholder="Quito"
                    required
                    {{on "input" (fn this.updateField "regCiudad")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-provincia">Provincia *</label>
                  <input
                    type="text"
                    id="reg-provincia"
                    class="campo-control"
                    value={{this.regProvincia}}
                    placeholder="Pichincha"
                    required
                    {{on "input" (fn this.updateField "regProvincia")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="reg-codigopostal">Cód. Postal</label>
                  <input
                    type="text"
                    id="reg-codigopostal"
                    class="campo-control"
                    value={{this.regCodigoPostal}}
                    placeholder="170102"
                    {{on "input" (fn this.updateField "regCodigoPostal")}}
                  />
                </div>
              </div>

              <div class="campo-grupo">
                <label class="campo-etiqueta" for="reg-referencia">Referencia de ubicación</label>
                <input
                  type="text"
                  id="reg-referencia"
                  class="campo-control"
                  value={{this.regReferencia}}
                  placeholder="Frente al parque, edificio azul..."
                  {{on "input" (fn this.updateField "regReferencia")}}
                />
              </div>

              <div class="campo-grupo">
                <label class="campo-etiqueta" for="reg-clave">Contraseña *</label>
                <input
                  type="password"
                  id="reg-clave"
                  class="campo-control"
                  autocomplete="new-password"
                  value={{this.regClave}}
                  placeholder="Mínimo 6 caracteres"
                  minlength="6"
                  required
                  {{on "input" (fn this.updateField "regClave")}}
                />
              </div>

              <button
                type="submit"
                class="boton-primario u-s-9dd5f1"
                disabled={{this.isSubmitting}}
              >
                {{if this.isSubmitting "Creando cuenta..." "Guardar cuenta y facturar →"}}
              </button>
            </form>
          {{/if}}
        </div>
      </div>
    {{/if}}
  </template>
}
