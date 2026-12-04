import Service, { service } from '@ember/service';
import config from 'dermakor-ember/config/environment';

const DEFAULT_TIMEOUT_MS = 18000;

export default class ApiService extends Service {
  @service auth;

  get baseUrl() {
    if (typeof window !== 'undefined' && window.DERMAKOR_API_URL) {
      return String(window.DERMAKOR_API_URL).replace(/\/+$/, '');
    }
    const configured =
      config.APP?.API_BASE_URL || 'https://dermakorbackendapi.vercel.app';
    return String(configured).replace(/\/+$/, '');
  }

  buildUrl(endpoint) {
    const clean = String(endpoint || '').trim();
    if (/^https?:\/\//i.test(clean)) return clean;
    const prefixed = clean.startsWith('/') ? clean : `/${clean}`;
    return `${this.baseUrl}${prefixed}`;
  }

  async request(endpoint, options = {}) {
    const {
      method = 'GET',
      body,
      headers: extraHeaders = {},
      skipAuth = false,
      timeoutMs = DEFAULT_TIMEOUT_MS,
    } = options;

    const headers = {
      Accept: 'application/json',
      ...extraHeaders,
    };

    if (body !== undefined && !headers['Content-Type']) {
      headers['Content-Type'] = 'application/json';
    }

    const token = skipAuth ? '' : this.auth.validToken;
    if (token) {
      headers.Authorization = `Bearer ${token}`;
    }

    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), timeoutMs);

    let response;
    try {
      // eslint-disable-next-line warp-drive/no-external-request-patterns
      response = await fetch(this.buildUrl(endpoint), {
        method,
        headers,
        body:
          body !== undefined && typeof body !== 'string'
            ? JSON.stringify(body)
            : body,
        signal: controller.signal,
      });
    } catch (err) {
      window.clearTimeout(timer);
      if (err?.name === 'AbortError') {
        const timeoutErr = new Error(
          'Tiempo de espera agotado al conectar con el servidor DERMAKOR.'
        );
        timeoutErr.status = 408;
        throw timeoutErr;
      }
      const netErr = new Error(
        'No fue posible conectar con la API de DERMAKOR. Verifica tu conexión.'
      );
      netErr.status = 0;
      throw netErr;
    }
    window.clearTimeout(timer);

    const contentType = response.headers.get('content-type') || '';
    const data = contentType.includes('application/json')
      ? await response.json().catch(() => null)
      : await response.text().catch(() => null);

    if (response.status === 401 && !skipAuth && this.auth.isAuthenticated) {
      this.auth.clearSession(
        'Tu sesión ha expirado. Por favor vuelve a iniciar sesión.'
      );
    }

    if (!response.ok) {
      const message =
        (data && typeof data === 'object' && (data.error || data.message)) ||
        `Error del servidor (HTTP ${response.status})`;
      const error = new Error(message);
      error.status = response.status;
      error.payload = data;
      throw error;
    }

    return data;
  }
}
