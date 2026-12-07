import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { isJwtExpired } from 'dermakor-ember/utils/dermakor';

const TOKEN_KEY = 'dermakor_jwt_token';
const USER_KEY = 'dermakor_usuario_sesion';

export default class AuthService extends Service {
  @service api;
  @service router;
  @service toast;

  @tracked user = null;
  @tracked token = '';
  @tracked isModalOpen = false;
  @tracked activeTab = 'login';
  @tracked modalFeedback = '';
  @tracked modalFeedbackOk = false;
  @tracked pendingReturnRoute = null;

  constructor() {
    super(...arguments);
    this._hydrateFromSession();
  }

  _hydrateFromSession() {
    try {
      // Limpia copias heredadas de localStorage para reducir superficie XSS
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);

      const savedToken = sessionStorage.getItem(TOKEN_KEY) || '';
      const rawUser = sessionStorage.getItem(USER_KEY);
      const savedUser = rawUser ? JSON.parse(rawUser) : null;

      if (savedToken && !isJwtExpired(savedToken) && savedUser) {
        this.token = savedToken;
        this.user = savedUser;
      } else if (savedToken) {
        this.clearSession();
      }
    } catch {
      this.clearSession();
    }
  }

  get validToken() {
    if (!this.token) return '';
    if (isJwtExpired(this.token)) {
      this.clearSession('Tu sesión ha expirado. Inicia sesión nuevamente.');
      return '';
    }
    return this.token;
  }

  get isAuthenticated() {
    return Boolean(this.validToken && this.user);
  }

  get isAdmin() {
    return Boolean(
      this.isAuthenticated &&
        String(this.user?.role || '').toLowerCase() === 'admin'
    );
  }

  get displayName() {
    return (
      this.user?.nombre || this.user?.username || this.user?.correo || 'Cliente'
    );
  }

  _saveSession(token, user) {
    this.token = token || '';
    this.user = user || null;
    try {
      if (token) sessionStorage.setItem(TOKEN_KEY, token);
      if (user) sessionStorage.setItem(USER_KEY, JSON.stringify(user));
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
    } catch {
      // Silencioso en modos restringidos de privacidad
    }
  }

  clearSession(noticeMessage = '') {
    this.token = '';
    this.user = null;
    try {
      sessionStorage.removeItem(TOKEN_KEY);
      sessionStorage.removeItem(USER_KEY);
      sessionStorage.removeItem('dermakor_checkout_cliente');
      sessionStorage.removeItem('dermakor_ultima_factura');
      sessionStorage.removeItem('dermakor_cupon');
      sessionStorage.removeItem('dermakor_envio_sel');
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
    } catch {
      // No-op
    }
    if (noticeMessage) {
      this.toast.show(noticeMessage);
    }
  }

  openModal = (tab = 'login', returnRoute = null) => {
    this.activeTab = tab === 'registro' ? 'registro' : 'login';
    this.modalFeedback = '';
    this.modalFeedbackOk = false;
    this.pendingReturnRoute = returnRoute;
    this.isModalOpen = true;
  };

  closeModal = () => {
    this.isModalOpen = false;
    this.modalFeedback = '';
    this.pendingReturnRoute = null;
  };

  switchTab = (tab) => {
    this.activeTab = tab === 'registro' ? 'registro' : 'login';
    this.modalFeedback = '';
  };

  async login(correo, clave) {
    this.modalFeedback = '';
    this.modalFeedbackOk = false;
    const res = await this.api.request('/api/auth/login', {
      method: 'POST',
      skipAuth: true,
      body: {
        correo: String(correo || '')
          .trim()
          .toLowerCase(),
        clave: String(clave || '').trim(),
      },
    });
    if (!res?.ok || !res?.token || !res?.usuario) {
      throw new Error(res?.error || 'Credenciales incorrectas.');
    }
    this._saveSession(res.token, res.usuario);
    const dest = this.pendingReturnRoute;
    this.closeModal();
    this.toast.show(`Bienvenido/a, ${this.displayName}`);
    if (dest) {
      this.router.transitionTo(dest);
    }
    return res;
  }

  async register(payload) {
    this.modalFeedback = '';
    this.modalFeedbackOk = false;
    const res = await this.api.request('/api/auth/register', {
      method: 'POST',
      skipAuth: true,
      body: payload,
    });
    if (!res?.ok || !res?.token || !res?.usuario) {
      throw new Error(res?.error || 'No se pudo completar el registro.');
    }
    this._saveSession(res.token, res.usuario);
    const dest = this.pendingReturnRoute;
    this.closeModal();
    this.toast.show('Cuenta creada correctamente. Sesión iniciada.');
    if (dest) {
      this.router.transitionTo(dest);
    }
    return res;
  }

  logout = () => {
    this.clearSession('Has cerrado sesión.');
    const current = this.router.currentRouteName;
    if (
      current === 'admin' ||
      current === 'checkout' ||
      current === 'pago'
    ) {
      this.router.transitionTo('index');
    }
  };
}
