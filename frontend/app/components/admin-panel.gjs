import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { formatMoney, assetUrl } from 'dermakor-ember/utils/dermakor';

function isEq(a, b) {
  return a === b;
}

function getProp(obj, key) {
  if (!obj || !key) return '';
  const val = obj[key];
  if (val === null || val === undefined) return '—';
  if (typeof val === 'object') return JSON.stringify(val);
  return String(val);
}

export default class AdminPanel extends Component {
  @service api;
  @service auth;
  @service catalog;

  @tracked activeTab = 'mis-pedidos';
  @tracked statusMsg = '';
  @tracked statusOk = true;
  @tracked archStatusText = 'Verificando conexión...';
  @tracked archStatusOk = true;

  // Mis Pedidos & Ventas Admin
  @tracked myOrders = [];
  @tracked allOrders = [];
  @tracked adminProducts = [];
  @tracked sedes = [];
  @tracked proveedores = [];
  @tracked empleados = [];

  // Formulario Producto Admin
  @tracked editingProdId = '';
  @tracked prodNombre = '';
  @tracked prodMarca = 'Dermclar';
  @tracked prodCategoria = 'Cuidado facial';
  @tracked prodPrecio = '';
  @tracked prodStock = '25';
  @tracked prodImagen = 'images/01_exoface.webp';

  // Venta rápida Admin
  @tracked ventaProdId = '';
  @tracked ventaCantidad = '1';
  @tracked ventaCliente = '';
  @tracked ventaEstado = 'PENDIENTE';

  // Kárdex & Lotes
  @tracked kardexProdId = '';
  @tracked kardexMovimientos = [];
  @tracked kardexResumen = null;
  @tracked lotesList = [];

  // Ajuste rápido
  @tracked ajusteProdId = '';
  @tracked ajusteLoteId = '';
  @tracked ajusteTipo = 'INGRESO';
  @tracked ajusteCantidad = '5';
  @tracked ajusteMotivo = 'Reabastecimiento manual';

  // 30 Tablas Meta
  @tracked entitiesMeta = [];
  @tracked selectedEntitySlug = 'productos';
  @tracked entityRows = [];
  @tracked entityCols = [];

  constructor() {
    super(...arguments);
    this._initLoad();
  }

  get originUrl() {
    return typeof window !== 'undefined' ? window.location.origin : 'N/A';
  }

  get backendApiUrl() {
    return `${this.api.baseUrl}/api`;
  }

  get currentProdPreviewSrc() {
    return assetUrl(this.prodImagen || 'images/01_exoface.webp');
  }

  async _initLoad() {
    this._checkArchitecture();
    if (!this.auth.isAuthenticated) return;
    if (this.auth.isAdmin) {
      this.activeTab = 'productos';
      await Promise.all([this.loadProducts(), this.loadMyOrders()]);
    } else {
      this.activeTab = 'mis-pedidos';
      await this.loadMyOrders();
    }
  }

  async _checkArchitecture() {
    try {
      const res = await this.catalog.fetchSystemStatus();
      const ok = Boolean(res?.ok || res?.status === 'ok');
      const tablas = res?.total_tablas_mvc || 30;
      const prods =
        typeof res?.total_productos === 'number'
          ? ` · ${res.total_productos} productos`
          : '';
      this.archStatusText = ok
        ? `Conectado (Supabase + Prisma ORM · ${tablas} tablas${prods})`
        : 'Respuesta recibida del backend';
      this.archStatusOk = ok;
    } catch (err) {
      this.archStatusText = `Sin conexión (${err?.message || 'error'})`;
      this.archStatusOk = false;
    }
  }

  setStatus(msg, ok = true) {
    this.statusMsg = msg;
    this.statusOk = ok;
  }

  updateField = (field, event) => {
    this[field] = event.target.value;
  };

  switchTab = async (tab) => {
    this.activeTab = tab;
    this.statusMsg = '';
    if (tab === 'mis-pedidos') await this.loadMyOrders();
    if (tab === 'productos') await this.loadProducts();
    if (tab === 'pedidos-admin') await this.loadAllOrders();
    if (tab === 'kardex') await this.loadKardexSection();
    if (tab === 'tablas') await this.loadEntitiesTab();
  };

  loadMyOrders = async () => {
    try {
      const res = await this.api.request('/api/pedidos/mis-pedidos');
      this.myOrders = res?.pedidos || res?.data || [];
    } catch (err) {
      this.setStatus(err?.message || 'No se pudieron cargar tus pedidos.', false);
    }
  };

  loadProducts = async () => {
    try {
      const list = await this.catalog.loadProducts(true);
      this.adminProducts = [...list].sort((a, b) =>
        String(b.id_producto_db || '').localeCompare(
          String(a.id_producto_db || '')
        )
      );
      if (!this.ventaProdId && this.adminProducts[0]) {
        this.ventaProdId =
          this.adminProducts[0].id_producto_db || this.adminProducts[0].id;
      }
      if (!this.kardexProdId && this.adminProducts[0]) {
        this.kardexProdId =
          this.adminProducts[0].id_producto_db || this.adminProducts[0].id;
      }
      if (!this.ajusteProdId && this.adminProducts[0]) {
        this.ajusteProdId =
          this.adminProducts[0].id_producto_db || this.adminProducts[0].id;
      }
    } catch (err) {
      this.setStatus(err?.message || 'Error al cargar catálogo.', false);
    }
  };

  editProduct = (prod) => {
    this.editingProdId = prod.id_producto_db || prod.id || '';
    this.prodNombre = prod.nombre || '';
    this.prodMarca = prod.marca || 'Dermclar';
    this.prodCategoria = prod.categoria || 'Cuidado facial';
    this.prodPrecio = String(Number(prod.precio || 0));
    this.prodStock = String(Number(prod.stock || 25));
    this.prodImagen = prod.imagen || 'images/01_exoface.webp';
  };

  resetProductForm = () => {
    this.editingProdId = '';
    this.prodNombre = '';
    this.prodMarca = 'Dermclar';
    this.prodCategoria = 'Cuidado facial';
    this.prodPrecio = '';
    this.prodStock = '25';
    this.prodImagen = 'images/01_exoface.webp';
  };

  saveProduct = async (event) => {
    event.preventDefault();
    const payload = {
      nombre: this.prodNombre.trim(),
      marca: this.prodMarca.trim() || 'Dermclar',
      categoria: this.prodCategoria.trim() || 'Cuidado facial',
      precio: Number(this.prodPrecio),
      stock: Number.parseInt(this.prodStock || '25', 10),
      imagen: this.prodImagen.trim() || 'images/01_exoface.webp',
    };
    try {
      if (this.editingProdId) {
        await this.api.request(
          `/api/productos/${encodeURIComponent(this.editingProdId)}`,
          { method: 'PUT', body: payload }
        );
        this.setStatus('Producto actualizado correctamente en Supabase.', true);
      } else {
        await this.api.request('/api/productos', {
          method: 'POST',
          body: payload,
        });
        this.setStatus('Producto creado correctamente con JWT Admin.', true);
      }
      this.resetProductForm();
      await this.loadProducts();
    } catch (err) {
      this.setStatus(err?.message || 'Error al guardar producto.', false);
    }
  };

  deleteProduct = async (prod) => {
    const id = prod.id_producto_db || prod.id;
    if (!window.confirm(`¿Desactivar producto "${prod.nombre}"?`)) return;
    try {
      await this.api.request(`/api/productos/${encodeURIComponent(id)}`, {
        method: 'DELETE',
      });
      this.setStatus(`Producto "${prod.nombre}" desactivado.`, true);
      await this.loadProducts();
    } catch (err) {
      this.setStatus(err?.message || 'Error al eliminar producto.', false);
    }
  };

  loadAllOrders = async () => {
    try {
      const [res] = await Promise.all([
        this.api.request('/api/pedidos'),
        this.loadProducts(),
      ]);
      this.allOrders = Array.isArray(res) ? res : res?.data || [];
    } catch (err) {
      this.setStatus(err?.message || 'No se pudieron cargar pedidos.', false);
    }
  };

  submitQuickSale = async (event) => {
    event.preventDefault();
    try {
      const res = await this.api.request('/api/v1/inventario/ventas', {
        method: 'POST',
        body: {
          cliente_nombre: this.ventaCliente.trim() || 'Cliente Mostrador',
          estado_inicial: this.ventaEstado || 'PENDIENTE',
          items: [
            {
              id_producto: this.ventaProdId,
              cantidad: Number.parseInt(this.ventaCantidad || '1', 10),
            },
          ],
        },
      });
      this.setStatus(
        `Pedido ${res?.ped_numero || res?.id_pedido || ''} registrado en estado ${this.ventaEstado}.`,
        true
      );
      this.ventaCliente = '';
      await this.loadAllOrders();
    } catch (err) {
      this.setStatus(err?.message || 'Error al registrar venta/reserva.', false);
    }
  };

  approveOrder = async (order) => {
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(order.id_pedido)}/aprobar`,
        { method: 'POST', body: {} }
      );
      this.setStatus(`Pedido ${order.ped_numero} aprobado y pagado.`, true);
      await this.loadAllOrders();
    } catch (err) {
      this.setStatus(err?.message || 'No se pudo aprobar el pedido.', false);
    }
  };

  cancelOrder = async (order) => {
    if (!window.confirm(`¿Cancelar pedido ${order.ped_numero} y devolver stock?`)) {
      return;
    }
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(order.id_pedido)}/cancelar`,
        { method: 'POST', body: { motivo: 'Cancelado desde Panel Admin Ember' } }
      );
      this.setStatus(`Pedido ${order.ped_numero} cancelado y stock revertido.`, true);
      await this.loadAllOrders();
    } catch (err) {
      this.setStatus(err?.message || 'No se pudo cancelar el pedido.', false);
    }
  };

  loadKardexSection = async () => {
    try {
      await this.loadProducts();
      const [sedesRes, empRes] = await Promise.all([
        this.api.request('/api/v1/sedes?raw=true').catch(() => ({ data: [] })),
        this.api.request('/api/v1/empleados?raw=true').catch(() => ({ data: [] })),
      ]);
      this.sedes = Array.isArray(sedesRes) ? sedesRes : sedesRes?.data || [];
      this.empleados = Array.isArray(empRes) ? empRes : empRes?.data || [];
      await this.queryKardex();
    } catch (err) {
      this.setStatus(err?.message || 'Error al cargar Kárdex.', false);
    }
  };

  queryKardex = async () => {
    if (!this.kardexProdId) return;
    try {
      const [kData, lData] = await Promise.all([
        this.api.request(
          `/api/v1/inventario/kardex?id_producto=${encodeURIComponent(this.kardexProdId)}`
        ),
        this.api.request(
          `/api/v1/inventario/lotes?id_producto=${encodeURIComponent(this.kardexProdId)}`
        ),
      ]);
      this.kardexResumen = kData || null;
      this.kardexMovimientos = kData?.movimientos || [];
      this.lotesList = lData?.lotes || [];
      if (this.lotesList[0]) {
        this.ajusteLoteId = this.lotesList[0].id_lote;
      }
    } catch (err) {
      this.setStatus(err?.message || 'Error al consultar Kárdex y lotes.', false);
    }
  };

  onSelectKardexProd = async (event) => {
    this.kardexProdId = event.target.value;
    this.ajusteProdId = event.target.value;
    await this.queryKardex();
  };

  submitAjuste = async (event) => {
    event.preventDefault();
    try {
      const res = await this.api.request('/api/v1/inventario/ajustes', {
        method: 'POST',
        body: {
          id_sede: this.sedes[0]?.id_sede || 'SED0000001',
          id_empleado: this.empleados[0]?.id_empleado || 'EMP0000001',
          tipo: this.ajusteTipo,
          motivo: this.ajusteMotivo,
          observacion: 'Ajuste ejecutado desde Panel Ember',
          items: [
            {
              id_producto: this.ajusteProdId || this.kardexProdId,
              id_lote: this.ajusteLoteId || undefined,
              cantidad: Number.parseInt(this.ajusteCantidad || '1', 10),
            },
          ],
        },
      });
      this.setStatus(
        `Ajuste ${res?.ajuste?.aju_numero || ''} registrado y stock actualizado.`,
        true
      );
      await this.queryKardex();
    } catch (err) {
      this.setStatus(err?.message || 'Error al registrar ajuste.', false);
    }
  };

  loadEntitiesTab = async () => {
    try {
      if (this.entitiesMeta.length === 0) {
        const meta = await this.api.request('/api/v1/meta/entidades');
        this.entitiesMeta = meta?.entidades || [];
      }
      await this.loadEntityRows(this.selectedEntitySlug);
    } catch (err) {
      this.setStatus(err?.message || 'No se pudieron cargar las tablas.', false);
    }
  };

  onSelectEntity = async (event) => {
    this.selectedEntitySlug = event.target.value;
    await this.loadEntityRows(this.selectedEntitySlug);
  };

  loadEntityRows = async (slug) => {
    try {
      const res =
        slug === 'productos'
          ? await this.catalog.loadProducts(true)
          : await this.api.request(`/api/v1/${encodeURIComponent(slug)}?raw=true`);
      const rows = Array.isArray(res) ? res : res?.data || [];
      this.entityRows = rows.slice(0, 50);
      this.entityCols =
        this.entityRows.length > 0
          ? Object.keys(this.entityRows[0]).slice(0, 6)
          : [];
    } catch (err) {
      this.setStatus(err?.message || 'Error cargando tabla.', false);
    }
  };

  <template>
    <div class="contenedor u-s-3bc429">
      <span class="u-s-1225d0">
        Inicio &gt; Centro de Gestión y Pedidos
      </span>
      <h1 class="u-s-a162a5">
        Centro de Gestión, Inventario y Pedidos
      </h1>
      <p class="u-s-4dea5a">
        Control protegido mediante JWT y autorización por roles (<code>admin</code> /
        <code>user</code>) en Ember.js.
      </p>

      <section class="u-s-1e6b1e"
        id="arquitectura-desacoplada-panel"
        aria-label="Estado de arquitectura desacoplada"
      >
        <h2 class="u-s-1a9099">
          Arquitectura Full Stack Separada (3 Capas Independientes)
        </h2>
        <div class="u-s-5d6a01"
        >
          <div class="u-s-807040">
            <strong class="u-s-80982d">
              Capa 3 — Frontend SPA (Ember 7)
            </strong>
            <span class="u-s-19fae4">Alojamiento: GitHub Pages</span>
            <code class="u-s-f5fc31">
              {{this.originUrl}}
            </code>
          </div>
          <div class="u-s-807040">
            <strong class="u-s-80982d">
              Capa 2 — Backend REST MVC
            </strong>
            <span class="u-s-19fae4">Alojamiento: Vercel Serverless</span>
            <code class="u-s-f5fc31">
              {{this.backendApiUrl}}
            </code>
          </div>
          <div class="u-s-807040">
            <strong class="u-s-80982d">
              Capa 1 — Datos (Supabase + Prisma)
            </strong>
            <span class="u-s-19fae4">ORM: Prisma sin SQL expuesto</span>
            <span
              class="u-fw-600 {{if this.archStatusOk 'u-col-emerald' 'u-col-red'}}"
            >
              {{this.archStatusText}}
            </span>
          </div>
        </div>
      </section>

      {{#if this.statusMsg}}
        <div
          class={{if this.statusOk "admin-alert-ok" "admin-alert-err"}}
          role="alert"
          aria-live="polite"
        >
          {{this.statusMsg}}
        </div>
      {{/if}}

      {{#if (isEq this.auth.isAuthenticated false)}}
        <div class="caja-formulario u-s-55acce">
          <h2 class="titulo-seccion-form">Autenticación requerida</h2>
          <p class="u-s-c71807">
            Inicia sesión para ver tus pedidos o administrar el catálogo, inventario y
            tablas (si posees rol <code>admin</code>).
          </p>
          <button
            type="button"
            class="boton-primario"
            {{on "click" (fn this.auth.openModal "login" null)}}
          >
            Iniciar Sesión ahora →
          </button>
        </div>
      {{else}}
        <div class="admin-tabs-bar" role="tablist" aria-label="Secciones de gestión">
          {{#if this.auth.isAdmin}}
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'productos') 'activo'}}"
              {{on "click" (fn this.switchTab "productos")}}
            >
              📦 Catálogo ({{this.adminProducts.length}})
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'pedidos-admin') 'activo'}}"
              {{on "click" (fn this.switchTab "pedidos-admin")}}
            >
              🧾 Ventas y Reservas
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'kardex') 'activo'}}"
              {{on "click" (fn this.switchTab "kardex")}}
            >
              📊 Kárdex y Lotes FEFO
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'tablas') 'activo'}}"
              {{on "click" (fn this.switchTab "tablas")}}
            >
              🗄️ 30 Tablas Supabase
            </button>
          {{/if}}
          <button
            type="button"
            class="admin-tab-btn {{if (isEq this.activeTab 'mis-pedidos') 'activo'}}"
            {{on "click" (fn this.switchTab "mis-pedidos")}}
          >
            🛍️ Mis Pedidos
          </button>
        </div>

        {{#if (isEq this.activeTab "mis-pedidos")}}
          <div class="caja-formulario">
            <h2 class="titulo-seccion-form">Historial de Mis Pedidos</h2>
            {{#if this.myOrders.length}}
              <div class="tabla-admin-wrap">
                <table class="tabla-admin">
                  <thead>
                    <tr>
                      <th>Número</th>
                      <th>Estado</th>
                      <th>Total</th>
                      <th>Fecha</th>
                    </tr>
                  </thead>
                  <tbody>
                    {{#each this.myOrders as |ped|}}
                      <tr>
                        <td><strong>{{if ped.ped_numero ped.ped_numero ped.id_pedido}}</strong></td>
                        <td>{{ped.estado}}</td>
                        <td>{{formatMoney ped.total}}</td>
                        <td>{{ped.createdAt}}</td>
                      </tr>
                    {{/each}}
                  </tbody>
                </table>
              </div>
            {{else}}
              <p class="u-s-6c3263">Aún no registras pedidos en esta cuenta.</p>
            {{/if}}
          </div>
        {{/if}}

        {{#if (isEq this.activeTab "productos")}}
          <div class="caja-formulario u-s-dc2cb2">
            <h2 class="titulo-seccion-form">
              {{if this.editingProdId "Editar Producto" "Registrar Nuevo Producto"}}
            </h2>
            <form {{on "submit" this.saveProduct}}>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-nombre">Nombre del producto *</label>
                  <input
                    id="emb-prod-nombre"
                    type="text"
                    class="campo-control"
                    value={{this.prodNombre}}
                    required
                    {{on "input" (fn this.updateField "prodNombre")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-marca">Marca *</label>
                  <input
                    id="emb-prod-marca"
                    type="text"
                    class="campo-control"
                    value={{this.prodMarca}}
                    required
                    {{on "input" (fn this.updateField "prodMarca")}}
                  />
                </div>
              </div>
              <div class="fila-formulario tres">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-cat">Categoría</label>
                  <input
                    id="emb-prod-cat"
                    type="text"
                    class="campo-control"
                    value={{this.prodCategoria}}
                    {{on "input" (fn this.updateField "prodCategoria")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-precio">Precio PVP ($) *</label>
                  <input
                    id="emb-prod-precio"
                    type="number"
                    step="0.01"
                    min="0.01"
                    class="campo-control"
                    value={{this.prodPrecio}}
                    required
                    {{on "input" (fn this.updateField "prodPrecio")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-stock">Stock inicial</label>
                  <input
                    id="emb-prod-stock"
                    type="number"
                    min="0"
                    class="campo-control"
                    value={{this.prodStock}}
                    {{on "input" (fn this.updateField "prodStock")}}
                  />
                </div>
              </div>
              <div class="campo-grupo">
                <label class="campo-etiqueta" for="emb-prod-img">Ruta de imagen WebP</label>
                <div class="u-s-50db1e">
                  <input
                    id="emb-prod-img"
                    type="text"
                    class="campo-control"
                    value={{this.prodImagen}}
                    {{on "input" (fn this.updateField "prodImagen")}}
                  />
                  <img
                    src={{this.currentProdPreviewSrc}}
                    class="admin-prod-thumb"
                    width="44"
                    height="44"
                    alt="Vista previa de producto"
                  />
                </div>
              </div>
              <div class="u-s-618605">
                <button type="submit" class="boton-primario">
                  {{if this.editingProdId "Guardar cambios" "Crear Producto"}}
                </button>
                {{#if this.editingProdId}}
                  <button
                    type="button"
                    class="boton-secundario"
                    {{on "click" this.resetProductForm}}
                  >
                    Cancelar edición
                  </button>
                {{/if}}
              </div>
            </form>
          </div>

          <div class="tabla-admin-wrap">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Producto</th>
                  <th>Categoría</th>
                  <th>Precio</th>
                  <th>Disponible</th>
                  <th>Acciones</th>
                </tr>
              </thead>
              <tbody>
                {{#each this.adminProducts as |p|}}
                  <tr>
                    <td>
                      <div class="u-s-54a40d">
                        <img
                          src={{assetUrl p.imagen}}
                          class="admin-prod-thumb"
                          width="44"
                          height="44"
                          loading="lazy"
                          alt={{p.nombre}}
                        />
                        <div>
                          <strong>{{p.nombre}}</strong>
                          <div class="u-s-483e42">{{p.marca}}</div>
                        </div>
                      </div>
                    </td>
                    <td>{{p.categoria}}</td>
                    <td>{{formatMoney p.precio}}</td>
                    <td>{{p.stock}}</td>
                    <td>
                      <div class="u-s-f8a59a">
                        <button
                          type="button"
                          class="btn-accion-sm"
                          {{on "click" (fn this.editProduct p)}}
                        >
                          Editar
                        </button>
                        <button
                          type="button"
                          class="btn-accion-sm peligro"
                          {{on "click" (fn this.deleteProduct p)}}
                        >
                          Desactivar
                        </button>
                      </div>
                    </td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        {{/if}}

        {{#if (isEq this.activeTab "pedidos-admin")}}
          <div class="caja-formulario u-s-dc2cb2">
            <h2 class="titulo-seccion-form">Registrar Venta / Reserva Rápida</h2>
            <form {{on "submit" this.submitQuickSale}}>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-venta-prod">Producto</label>
                  <select
                    id="emb-venta-prod"
                    class="campo-control"
                    value={{this.ventaProdId}}
                    {{on "change" (fn this.updateField "ventaProdId")}}
                  >
                    {{#each this.adminProducts as |p|}}
                      <option value={{p.id_producto_db}}>
                        {{p.nombre}} (Disp: {{p.stock}}) — {{formatMoney p.precio}}
                      </option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-venta-qty">Cantidad</label>
                  <input
                    id="emb-venta-qty"
                    type="number"
                    min="1"
                    class="campo-control"
                    value={{this.ventaCantidad}}
                    {{on "input" (fn this.updateField "ventaCantidad")}}
                  />
                </div>
              </div>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-venta-cli">Cliente</label>
                  <input
                    id="emb-venta-cli"
                    type="text"
                    class="campo-control"
                    placeholder="Nombre del cliente"
                    value={{this.ventaCliente}}
                    {{on "input" (fn this.updateField "ventaCliente")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-venta-est">Estado inicial</label>
                  <select
                    id="emb-venta-est"
                    class="campo-control"
                    value={{this.ventaEstado}}
                    {{on "change" (fn this.updateField "ventaEstado")}}
                  >
                    <option value="PENDIENTE">PENDIENTE (Reserva temporal)</option>
                    <option value="PAGADO">PAGADO (Venta directa)</option>
                  </select>
                </div>
              </div>
              <button type="submit" class="boton-primario">Registrar Pedido</button>
            </form>
          </div>

          <div class="tabla-admin-wrap">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Pedido</th>
                  <th>Cliente</th>
                  <th>Estado</th>
                  <th>Total</th>
                  <th>Acciones</th>
                </tr>
              </thead>
              <tbody>
                {{#each this.allOrders as |o|}}
                  <tr>
                    <td><strong>{{o.ped_numero}}</strong></td>
                    <td>{{if o.clienteNombre o.clienteNombre o.userId}}</td>
                    <td>{{o.estado}}</td>
                    <td>{{formatMoney o.total}}</td>
                    <td>
                      <div class="u-s-f8a59a">
                        {{#if (isEq o.estado "PENDIENTE")}}
                          <button
                            type="button"
                            class="btn-accion-sm"
                            {{on "click" (fn this.approveOrder o)}}
                          >
                            Aprobar
                          </button>
                          <button
                            type="button"
                            class="btn-accion-sm peligro"
                            {{on "click" (fn this.cancelOrder o)}}
                          >
                            Cancelar
                          </button>
                        {{else}}
                          <span class="u-s-13954c">Cerrado</span>
                        {{/if}}
                      </div>
                    </td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        {{/if}}

        {{#if (isEq this.activeTab "kardex")}}
          <div class="caja-formulario u-s-7002f9">
            <h2 class="titulo-seccion-form">Kárdex y Lotes FEFO</h2>
            <div class="campo-grupo">
              <label class="campo-etiqueta" for="emb-kardex-prod">Seleccionar producto</label>
              <select
                id="emb-kardex-prod"
                class="campo-control"
                value={{this.kardexProdId}}
                {{on "change" this.onSelectKardexProd}}
              >
                {{#each this.adminProducts as |p|}}
                  <option value={{p.id_producto_db}}>
                    {{p.nombre}} ({{p.id_producto_db}})
                  </option>
                {{/each}}
              </select>
            </div>

            {{#if this.kardexResumen}}
              <div class="admin-resumen-grid">
                <div class="admin-resumen-card">
                  <span class="admin-resumen-label">Stock Físico</span>
                  <span class="admin-resumen-value">{{this.kardexResumen.stock_fisico}}</span>
                </div>
                <div class="admin-resumen-card por-vencer">
                  <span class="admin-resumen-label">Reservado</span>
                  <span class="admin-resumen-value">{{this.kardexResumen.stock_reservado}}</span>
                </div>
                <div class="admin-resumen-card vigente">
                  <span class="admin-resumen-label">Disponible</span>
                  <span class="admin-resumen-value">{{this.kardexResumen.stock_disponible}}</span>
                </div>
              </div>
            {{/if}}

            <form class="u-s-a81293" {{on "submit" this.submitAjuste}}>
              <h3 class="u-s-9e8a91">Registrar Ajuste Rápido de Lote</h3>
              <div class="fila-formulario tres">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-aj-tipo">Tipo</label>
                  <select
                    id="emb-aj-tipo"
                    class="campo-control"
                    value={{this.ajusteTipo}}
                    {{on "change" (fn this.updateField "ajusteTipo")}}
                  >
                    <option value="INGRESO">INGRESO (+)</option>
                    <option value="EGRESO">EGRESO (-)</option>
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-aj-qty">Cantidad</label>
                  <input
                    id="emb-aj-qty"
                    type="number"
                    min="1"
                    class="campo-control"
                    value={{this.ajusteCantidad}}
                    {{on "input" (fn this.updateField "ajusteCantidad")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-aj-mot">Motivo</label>
                  <input
                    id="emb-aj-mot"
                    type="text"
                    class="campo-control"
                    value={{this.ajusteMotivo}}
                    {{on "input" (fn this.updateField "ajusteMotivo")}}
                  />
                </div>
              </div>
              <button type="submit" class="boton-primario">Aplicar Ajuste</button>
            </form>
          </div>

          <div class="tabla-admin-wrap u-s-7002f9">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Lote</th>
                  <th>Caducidad</th>
                  <th>Stock</th>
                  <th>Estado</th>
                </tr>
              </thead>
              <tbody>
                {{#each this.lotesList as |l|}}
                  <tr>
                    <td><strong>{{l.lot_numero}}</strong> ({{l.id_lote}})</td>
                    <td>{{l.lot_fecha_caducidad}}</td>
                    <td>{{l.lot_stock_actual}}</td>
                    <td>{{l.lot_estado}}</td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>

          <div class="tabla-admin-wrap">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Fecha</th>
                  <th>Tipo</th>
                  <th>Cantidad</th>
                  <th>Detalle</th>
                </tr>
              </thead>
              <tbody>
                {{#each this.kardexMovimientos as |m|}}
                  <tr>
                    <td>{{m.fecha}}</td>
                    <td><span class="kardex-badge">{{m.tipo}}</span></td>
                    <td>{{m.cantidad}}</td>
                    <td>{{m.detalle}}</td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        {{/if}}

        {{#if (isEq this.activeTab "tablas")}}
          <div class="caja-formulario u-s-7002f9">
            <h2 class="titulo-seccion-form">Explorador de 30 Tablas (Prisma + Supabase)</h2>
            <div class="campo-grupo">
              <label class="campo-etiqueta" for="emb-ent-select">Entidad relacional</label>
              <select
                id="emb-ent-select"
                class="campo-control"
                value={{this.selectedEntitySlug}}
                {{on "change" this.onSelectEntity}}
              >
                {{#each this.entitiesMeta as |ent|}}
                  <option value={{ent.slug}}>{{ent.titulo}} ({{ent.slug}})</option>
                {{/each}}
              </select>
            </div>
          </div>

          <div class="tabla-admin-wrap">
            <table class="tabla-admin">
              <thead>
                <tr>
                  {{#each this.entityCols as |col|}}
                    <th>{{col}}</th>
                  {{/each}}
                </tr>
              </thead>
              <tbody>
                {{#each this.entityRows as |row|}}
                  <tr>
                    {{#each this.entityCols as |col|}}
                      <td>{{getProp row col}}</td>
                    {{/each}}
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        {{/if}}
      {{/if}}
    </div>
  </template>
}
