import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

const CART_KEY = 'dermakor_carrito';
const COUPON_KEY = 'dermakor_cupon';
const SHIPPING_KEY = 'dermakor_envio_sel';
const BILLING_KEY = 'dermakor_checkout_cliente';
const INVOICE_KEY = 'dermakor_ultima_factura';

export const SHIPPING_OPTIONS = [
  {
    id: 'servientrega_urbano',
    nombre: 'Servientrega Urbano (Pichincha y Guayas)',
    descripcion: 'Entrega en 24 a 48 horas hábiles con número de guía oficial.',
    costo: 3.75,
    sede: 'Matriz Quito - Edificio La Casa',
  },
  {
    id: 'servientrega_nacional',
    nombre: 'Servientrega Nacional (Otras Provincias del Ecuador)',
    descripcion: 'Entrega asegurada en 48 a 72 horas hábiles a cualquier cantón.',
    costo: 6.5,
    sede: 'Matriz Quito - Edificio La Casa',
  },
  {
    id: 'express_motorizado',
    nombre: 'Envío Express Motorizado (Mismo Día - Urbano)',
    descripcion: 'Entrega el mismo día para órdenes confirmadas antes de las 14:00.',
    costo: 5.25,
    sede: 'Matriz Quito - Edificio La Casa',
  },
  {
    id: 'retiro_oficina',
    nombre: 'Retiro en Distribuidor Autorizado (Quito - Edificio La Casa)',
    descripcion: 'Retiro inmediato sin costo presentando cédula y número de pedido.',
    costo: 0,
    sede: 'Matriz Quito - Edificio La Casa',
  },
];

export default class CartService extends Service {
  @service api;
  @service auth;
  @service catalog;
  @service toast;

  @tracked items = [];
  @tracked cupon = null;
  @tracked shippingId = 'servientrega_urbano';
  @tracked billingData = null;
  @tracked lastInvoice = null;
  @tracked lastAddedId = null;
  @tracked lastAddedQty = 0;

  constructor() {
    super(...arguments);
    this._hydrate();
  }

  _hydrate() {
    try {
      const rawItems = localStorage.getItem(CART_KEY);
      const parsedItems = rawItems ? JSON.parse(rawItems) : [];
      this.items = Array.isArray(parsedItems) ? parsedItems : [];

      const rawCupon = sessionStorage.getItem(COUPON_KEY);
      this.cupon = rawCupon ? JSON.parse(rawCupon) : null;

      const savedShip = sessionStorage.getItem(SHIPPING_KEY);
      if (savedShip && SHIPPING_OPTIONS.some((o) => o.id === savedShip)) {
        this.shippingId = savedShip;
      }

      const rawBilling = sessionStorage.getItem(BILLING_KEY);
      this.billingData = rawBilling ? JSON.parse(rawBilling) : null;

      const rawInvoice =
        sessionStorage.getItem(INVOICE_KEY) ||
        localStorage.getItem(INVOICE_KEY);
      this.lastInvoice = rawInvoice ? JSON.parse(rawInvoice) : null;
    } catch {
      this.items = [];
    }
  }

  _persistCart() {
    try {
      localStorage.setItem(CART_KEY, JSON.stringify(this.items));
    } catch {
      // No-op
    }
  }

  get totalItems() {
    return this.items.reduce(
      (sum, item) => sum + Number(item.cantidad || 0),
      0
    );
  }

  get isEmpty() {
    return this.items.length === 0;
  }

  get selectedShipping() {
    return (
      SHIPPING_OPTIONS.find((o) => o.id === this.shippingId) ||
      SHIPPING_OPTIONS[0]
    );
  }

  get shippingCost() {
    return this.isEmpty ? 0 : Number(this.selectedShipping.costo || 0);
  }

  get subtotal() {
    const val = this.items.reduce(
      (acc, item) =>
        acc + Number(item.precio || 0) * Number(item.cantidad || 0),
      0
    );
    return Math.round(val * 100) / 100;
  }

  get discountAmount() {
    if (!this.cupon || this.subtotal <= 0) return 0;
    const raw =
      String(this.cupon.tipo || '').toUpperCase() === 'PORCENTAJE'
        ? this.subtotal * (Number(this.cupon.valor || 0) / 100)
        : Number(this.cupon.valor || 0);
    return Math.round(Math.min(this.subtotal, Math.max(0, raw)) * 100) / 100;
  }

  get netBase() {
    return Math.max(0, Math.round((this.subtotal - this.discountAmount) * 100) / 100);
  }

  get iva() {
    return Math.round(this.netBase * 0.15 * 100) / 100;
  }

  get total() {
    return (
      Math.round((this.netBase + this.iva + this.shippingCost) * 100) / 100
    );
  }

  addProduct(product, qty = 1) {
    if (!product) return false;
    const stockMax = Number(product.stock ?? 25);
    const requested = Math.max(1, Number.parseInt(qty, 10) || 1);
    const existing = this.items.find(
      (i) => i.id === product.id || i.id_producto_db === product.id_producto_db
    );
    const currentQty = existing ? Number(existing.cantidad || 0) : 0;

    if (stockMax <= 0 || currentQty + requested > stockMax) {
      this.toast.show(
        `Stock limitado: solo hay ${stockMax} unidad(es) disponibles de ${product.nombre}.`
      );
      return false;
    }

    if (existing) {
      this.items = this.items.map((item) =>
        item === existing
          ? { ...item, cantidad: item.cantidad + requested }
          : item
      );
    } else {
      this.items = [
        ...this.items,
        {
          id: product.id,
          id_producto_db: product.id_producto_db || product.id_producto || '',
          id_producto: product.id_producto_db || product.id_producto || product.id,
          nombre: product.nombre,
          presentacion: product.presentacion || '',
          tipoUso: product.tipoUso || 'casa',
          marca: product.marca || 'Dermclar',
          imagen: product.imagen || '',
          precio: Number(product.precio || 0),
          stockMax,
          cantidad: requested,
        },
      ];
    }

    this.lastAddedId = product.id;
    this.lastAddedQty = requested;
    this._persistCart();
    this.toast.show(`${product.nombre} añadido al carrito.`, () =>
      this.undoLastAdd()
    );
    return true;
  }

  undoLastAdd() {
    if (!this.lastAddedId || this.lastAddedQty <= 0) return;
    const target = this.items.find((i) => i.id === this.lastAddedId);
    if (!target) return;
    const newQty = target.cantidad - this.lastAddedQty;
    if (newQty <= 0) {
      this.items = this.items.filter((i) => i.id !== this.lastAddedId);
    } else {
      this.items = this.items.map((i) =>
        i.id === this.lastAddedId ? { ...i, cantidad: newQty } : i
      );
    }
    this.lastAddedId = null;
    this.lastAddedQty = 0;
    this._persistCart();
  }

  updateQuantity = (id, delta) => {
    const target = this.items.find((i) => i.id === id);
    if (!target) return;
    const nextQty = target.cantidad + delta;
    if (nextQty <= 0) {
      this.removeItem(id);
      return;
    }
    if (target.stockMax && nextQty > target.stockMax) {
      this.toast.show(
        `No puedes superar las ${target.stockMax} unidades disponibles.`
      );
      return;
    }
    this.items = this.items.map((i) =>
      i.id === id ? { ...i, cantidad: nextQty } : i
    );
    this._persistCart();
  };

  removeItem = (id) => {
    this.items = this.items.filter((i) => i.id !== id);
    this._persistCart();
  };

  clear() {
    this.items = [];
    this.cupon = null;
    this._persistCart();
    try {
      sessionStorage.removeItem(COUPON_KEY);
    } catch {
      // No-op
    }
  }

  selectShipping(id) {
    if (SHIPPING_OPTIONS.some((o) => o.id === id)) {
      this.shippingId = id;
      try {
        sessionStorage.setItem(SHIPPING_KEY, id);
      } catch {
        // No-op
      }
    }
  }

  saveBillingData(data) {
    this.billingData = data;
    try {
      sessionStorage.setItem(BILLING_KEY, JSON.stringify(data));
    } catch {
      // No-op
    }
  }

  async applyCoupon(rawCode) {
    const code = String(rawCode || '')
      .trim()
      .toUpperCase();
    if (!code) {
      this.cupon = null;
      try {
        sessionStorage.removeItem(COUPON_KEY);
      } catch {
        // No-op
      }
      return null;
    }

    const res = await this.api.request(
      `/api/cupon/${encodeURIComponent(code)}`,
      { skipAuth: true }
    );
    if (!res?.ok || !res?.cupon) {
      throw new Error(res?.error || 'Cupón inválido o expirado.');
    }
    this.cupon = res.cupon;
    try {
      sessionStorage.setItem(COUPON_KEY, JSON.stringify(res.cupon));
    } catch {
      // No-op
    }
    return res.cupon;
  }

  async submitOrder(clientePayload) {
    const cliente = clientePayload || this.billingData || this.auth.user;
    const ship = this.selectedShipping;

    const payloadCheckout = {
      cliente,
      items: this.items,
      cupon: this.cupon,
      envio: {
        nombre: ship.nombre,
        costo: ship.costo,
        sede: ship.sede,
      },
      totales: {
        subtotal: this.subtotal,
        descuento: this.discountAmount,
        iva: this.iva,
        flete: ship.costo,
        total: this.total,
      },
    };

    const resDb = await this.api.request('/api/pedidos', {
      method: 'POST',
      body: payloadCheckout,
    });

    const invoice = {
      pedNumero: resDb.ped_numero || resDb.id_pedido || 'PED-DERMAKOR',
      facNumero: resDb.fac_numero || '001-002-000001001',
      autorizacionSri: resDb.fac_autorizacion_sri || '',
      guiaTracking: resDb.guia_tracking || 'SERVI-EC-2026',
      fecha: new Date().toLocaleString('es-EC'),
      cliente,
      envio: payloadCheckout.envio,
      items: [...this.items],
      subtotal: resDb.subtotal ?? this.subtotal,
      descuento: resDb.descuento ?? this.discountAmount,
      iva: resDb.iva ?? this.iva,
      flete: ship.costo,
      total: resDb.total ?? resDb.fac_total ?? this.total,
    };

    this.lastInvoice = invoice;
    try {
      sessionStorage.setItem(INVOICE_KEY, JSON.stringify(invoice));
      localStorage.removeItem(INVOICE_KEY);
    } catch {
      // No-op
    }

    this.clear();
    this.catalog.invalidateCache();
    return invoice;
  }
}
