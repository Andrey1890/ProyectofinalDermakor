import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { assetUrl } from 'dermakor-ember/utils/dermakor';

const CACHE_KEY = 'dermakor_ember_catalogo_cache_v1';
const CACHE_TTL_MS = 60 * 1000;

export default class CatalogService extends Service {
  @service api;

  @tracked products = [];
  @tracked sedes = [];
  @tracked isLoading = false;
  @tracked loadError = '';
  @tracked loadedFromFallback = false;

  _inFlight = null;

  async loadProducts(force = false) {
    if (!force && this.products.length > 0) {
      return this.products;
    }

    if (!force && this._inFlight) {
      return this._inFlight;
    }

    if (!force) {
      const cached = this._readSessionCache();
      if (cached && cached.length > 0) {
        this.products = cached;
        return this.products;
      }
    }

    this.isLoading = true;
    this.loadError = '';

    this._inFlight = (async () => {
      try {
        const res = await this.api.request('/api/productos?limit=100', {
          skipAuth: true,
        });
        const rows = Array.isArray(res)
          ? res
          : Array.isArray(res?.data)
            ? res.data
            : [];
        if (rows.length > 0) {
          this.products = rows;
          this.loadedFromFallback = false;
          this._writeSessionCache(rows);
          return rows;
        }
        throw new Error('La API devolvió un catálogo vacío.');
      } catch (err) {
        this.loadError =
          err?.message || 'No se pudo cargar el catálogo en tiempo real.';
        const fallback = await this._loadLocalFallback();
        if (fallback.length > 0) {
          this.products = fallback;
          this.loadedFromFallback = true;
          return fallback;
        }
        return [];
      } finally {
        this.isLoading = false;
        this._inFlight = null;
      }
    })();

    return this._inFlight;
  }

  async loadProductById(id) {
    const list = await this.loadProducts();
    const match = list.find(
      (p) =>
        p.id === id || p.id_producto_db === id || p.id_producto === id
    );
    if (match) return match;

    try {
      const res = await this.api.request(
        `/api/productos/${encodeURIComponent(id)}`,
        { skipAuth: true }
      );
      return res?.producto || res || null;
    } catch {
      return null;
    }
  }

  async loadSedes() {
    if (this.sedes.length > 0) return this.sedes;
    try {
      const res = await this.api.request('/api/sedes', { skipAuth: true });
      const list = Array.isArray(res)
        ? res
        : Array.isArray(res?.data)
          ? res.data
          : [];
      this.sedes = list;
      return list;
    } catch {
      const fallback = [
        {
          id_sede: 'SED0000001',
          nombre: 'Matriz Quito - Edificio La Casa',
          direccion: 'Av. República E1-136 y Atahualpa, Of. 3',
          ciudad: 'Quito',
          telefono: '0996096996',
        },
      ];
      this.sedes = fallback;
      return fallback;
    }
  }

  async fetchSystemStatus() {
    return this.api.request('/api/status', { skipAuth: true });
  }

  invalidateCache() {
    this.products = [];
    try {
      sessionStorage.removeItem(CACHE_KEY);
    } catch {
      // No-op
    }
  }

  _readSessionCache() {
    try {
      const raw = sessionStorage.getItem(CACHE_KEY);
      if (!raw) return null;
      const parsed = JSON.parse(raw);
      if (
        parsed &&
        Array.isArray(parsed.data) &&
        Date.now() - Number(parsed.ts || 0) < CACHE_TTL_MS
      ) {
        return parsed.data;
      }
      return null;
    } catch {
      return null;
    }
  }

  _writeSessionCache(data) {
    try {
      sessionStorage.setItem(
        CACHE_KEY,
        JSON.stringify({ ts: Date.now(), data })
      );
    } catch {
      // No-op
    }
  }

  async _loadLocalFallback() {
    try {
      // eslint-disable-next-line warp-drive/no-external-request-patterns
      const resp = await fetch(assetUrl('data/productos.json'));
      if (!resp.ok) return [];
      const data = await resp.json();
      return Array.isArray(data) ? data : [];
    } catch {
      return [];
    }
  }
}
