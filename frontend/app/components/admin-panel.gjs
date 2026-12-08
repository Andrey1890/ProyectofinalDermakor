import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { formatMoney } from 'dermakor-ember/utils/dermakor';
import SuppliersManager from 'dermakor-ember/components/admin/suppliers-manager';
import PurchasesMasterDetail from 'dermakor-ember/components/admin/purchases-master-detail';
import ProductsManager from 'dermakor-ember/components/admin/products-manager';
import OrdersMasterDetail from 'dermakor-ember/components/admin/orders-master-detail';
import KardexAndTables from 'dermakor-ember/components/admin/kardex-and-tables';

function isEq(a, b) {
  return a === b;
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

  @tracked adminProducts = [];
  @tracked myOrders = [];
  @tracked preselectedSupplierId = null;

  // Modal de Confirmación In-App (reemplaza window.confirm)
  @tracked confirmState = null;
  @tracked isConfirmBusy = false;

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

  setStatus = (msg, ok = true) => {
    this.statusMsg = msg;
    this.statusOk = ok;
    if (typeof document !== 'undefined') {
      const alertEl = document.getElementById('admin-status-banner');
      if (alertEl) {
        alertEl.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      }
    }
  };

  dismissStatus = () => {
    this.statusMsg = '';
  };

  openConfirmModal = (opts) => {
    this.confirmState = opts;
  };

  closeConfirmModal = () => {
    if (this.isConfirmBusy) return;
    this.confirmState = null;
  };

  acceptConfirmModal = async () => {
    if (!this.confirmState?.onAccept || this.isConfirmBusy) return;
    this.isConfirmBusy = true;
    try {
      await this.confirmState.onAccept();
      this.confirmState = null;
    } finally {
      this.isConfirmBusy = false;
    }
  };

  switchTab = async (tab) => {
    this.activeTab = tab;
    if (tab === 'mis-pedidos') await this.loadMyOrders();
    if (tab === 'productos') await this.loadProducts();
  };

  startPurchaseForSupplier = (idProveedor) => {
    this.preselectedSupplierId = idProveedor;
    this.activeTab = 'compras';
  };

  clearInitialSupplier = () => {
    this.preselectedSupplierId = null;
  };

  loadMyOrders = async () => {
    try {
      const res = await this.api.request('/api/pedidos/mis-pedidos');
      this.myOrders = res?.pedidos || res?.data || [];
    } catch (err) {
      this.setStatus(
        err?.message || 'No se pudieron cargar tus pedidos.',
        false
      );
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
      this._checkArchitecture();
    } catch (err) {
      this.setStatus(err?.message || 'Error al cargar catálogo.', false);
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
        Operación integral Cabecera → Detalle protegida mediante JWT y autorización RBAC (<code>admin</code> / <code>user</code>).
      </p>

      <details class="diagnostico-sistema-collapsible u-mb-20" id="arquitectura-desacoplada-panel">
        <summary>
          Arquitectura Full Stack (3 Capas) — Estado:
          <span class="u-fw-600 {{if this.archStatusOk 'u-col-emerald' 'u-col-red'}}">
            {{this.archStatusText}}
          </span>
        </summary>
        <div class="u-s-5d6a01 u-mt-12">
          <div class="u-s-807040">
            <strong class="u-s-80982d">Capa 3 — Frontend SPA (Ember 7)</strong>
            <code class="u-s-f5fc31">{{this.originUrl}}</code>
          </div>
          <div class="u-s-807040">
            <strong class="u-s-80982d">Capa 2 — Backend REST MVC (Vercel)</strong>
            <code class="u-s-f5fc31">{{this.backendApiUrl}}</code>
          </div>
          <div class="u-s-807040">
            <strong class="u-s-80982d">Capa 1 — PostgreSQL + Prisma ORM</strong>
            <span>{{this.archStatusText}}</span>
          </div>
        </div>
      </details>

      {{#if this.statusMsg}}
        <div
          id="admin-status-banner"
          class="admin-status-flex {{if this.statusOk 'admin-alert-ok' 'admin-alert-err'}}"
          role="alert"
          aria-live="polite"
        >
          <span>{{this.statusMsg}}</span>
          <button
            type="button"
            class="btn-accion-sm"
            aria-label="Ocultar aviso"
            {{on "click" this.dismissStatus}}
          >
            ✕
          </button>
        </div>
      {{/if}}

      {{#if (isEq this.auth.isAuthenticated false)}}
        <div class="caja-formulario u-s-55acce">
          <h2 class="titulo-seccion-form">Autenticación requerida</h2>
          <p class="u-s-c71807">
            Inicia sesión para ver tus pedidos o administrar proveedores, compras, catálogo, ventas y tablas relacionales (si posees rol <code>admin</code>).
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
        {{#if this.auth.isAdmin}}
          <div class="admin-guia-bar" role="tablist" aria-label="Flujo guiado de administración">
            <button
              type="button"
              class="admin-guia-paso {{if (isEq this.activeTab 'proveedores') 'activo'}}"
              {{on "click" (fn this.switchTab "proveedores")}}
            >
              <span class="guia-num">1</span>
              <span>
                <strong>Proveedores</strong>
                <small>Crear, editar y asociar RUC</small>
              </span>
            </button>
            <button
              type="button"
              class="admin-guia-paso {{if (isEq this.activeTab 'compras') 'activo'}}"
              {{on "click" (fn this.switchTab "compras")}}
            >
              <span class="guia-num">2</span>
              <span>
                <strong>Compras (Cab./Det.)</strong>
                <small>Órdenes y recepción FEFO</small>
              </span>
            </button>
            <button
              type="button"
              class="admin-guia-paso {{if (isEq this.activeTab 'productos') 'activo'}}"
              {{on "click" (fn this.switchTab "productos")}}
            >
              <span class="guia-num">3</span>
              <span>
                <strong>Catálogo ({{this.adminProducts.length}})</strong>
                <small>Editar stock y publicar</small>
              </span>
            </button>
            <button
              type="button"
              class="admin-guia-paso {{if (isEq this.activeTab 'pedidos-admin') 'activo'}}"
              {{on "click" (fn this.switchTab "pedidos-admin")}}
            >
              <span class="guia-num">4</span>
              <span>
                <strong>Pedidos (Cab./Det.)</strong>
                <small>Registrar, editar y aprobar</small>
              </span>
            </button>
            <button
              type="button"
              class="admin-guia-paso {{if (isEq this.activeTab 'kardex') 'activo'}}"
              {{on "click" (fn this.switchTab "kardex")}}
            >
              <span class="guia-num">5</span>
              <span>
                <strong>Kárdex y Lotes</strong>
                <small>Trazabilidad y ajustes</small>
              </span>
            </button>
          </div>
        {{/if}}

        <div class="admin-tabs-bar" role="tablist" aria-label="Vistas adicionales">
          {{#if this.auth.isAdmin}}
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'proveedores') 'activo'}}"
              {{on "click" (fn this.switchTab "proveedores")}}
            >
              🏭 Proveedores
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'compras') 'activo'}}"
              {{on "click" (fn this.switchTab "compras")}}
            >
              🚚 Compras y Bodega
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'productos') 'activo'}}"
              {{on "click" (fn this.switchTab "productos")}}
            >
              📦 Catálogo Publicado
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'pedidos-admin') 'activo'}}"
              {{on "click" (fn this.switchTab "pedidos-admin")}}
            >
              🧾 Pedidos y Ventas
            </button>
            <button
              type="button"
              class="admin-tab-btn {{if (isEq this.activeTab 'kardex') 'activo'}}"
              {{on "click" (fn this.switchTab "kardex")}}
            >
              📊 Kárdex FEFO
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

        {{#if (isEq this.activeTab "proveedores")}}
          <SuppliersManager
            @onNotify={{this.setStatus}}
            @onConfirm={{this.openConfirmModal}}
            @onCreatePurchaseForSupplier={{this.startPurchaseForSupplier}}
          />
        {{/if}}

        {{#if (isEq this.activeTab "compras")}}
          <PurchasesMasterDetail
            @products={{this.adminProducts}}
            @initialSupplierId={{this.preselectedSupplierId}}
            @onClearInitialSupplier={{this.clearInitialSupplier}}
            @onNotify={{this.setStatus}}
            @onConfirm={{this.openConfirmModal}}
            @onRefreshCatalog={{this.loadProducts}}
            @onGoSuppliers={{fn this.switchTab "proveedores"}}
          />
        {{/if}}

        {{#if (isEq this.activeTab "productos")}}
          <ProductsManager
            @products={{this.adminProducts}}
            @onReloadProducts={{this.loadProducts}}
            @onNotify={{this.setStatus}}
            @onConfirm={{this.openConfirmModal}}
          />
        {{/if}}

        {{#if (isEq this.activeTab "pedidos-admin")}}
          <OrdersMasterDetail
            @products={{this.adminProducts}}
            @onNotify={{this.setStatus}}
            @onConfirm={{this.openConfirmModal}}
            @onRefreshCatalog={{this.loadProducts}}
          />
        {{/if}}

        {{#if (isEq this.activeTab "kardex")}}
          <KardexAndTables
            @mode="kardex"
            @products={{this.adminProducts}}
            @onNotify={{this.setStatus}}
            @onRefreshCatalog={{this.loadProducts}}
          />
        {{/if}}

        {{#if (isEq this.activeTab "tablas")}}
          <KardexAndTables
            @mode="tablas"
            @products={{this.adminProducts}}
            @onNotify={{this.setStatus}}
            @onConfirm={{this.openConfirmModal}}
            @onSwitchTab={{this.switchTab}}
            @onRefreshCatalog={{this.loadProducts}}
          />
        {{/if}}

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
      {{/if}}

      {{#if this.confirmState}}
        <div class="admin-modal-backdrop" role="presentation">
          <div
            class="admin-modal-dialog"
            role="dialog"
            aria-modal="true"
            aria-labelledby="titulo-confirm-admin"
          >
            <div class="admin-modal-header">
              <h3 id="titulo-confirm-admin" class="u-m-0">{{this.confirmState.title}}</h3>
              <button
                type="button"
                class="btn-accion-sm"
                aria-label="Cerrar confirmación"
                {{on "click" this.closeConfirmModal}}
              >
                ✕
              </button>
            </div>
            <p class="u-s-4dea5a">{{this.confirmState.message}}</p>
            <div class="admin-modal-footer">
              <button
                type="button"
                class="boton-secundario"
                disabled={{this.isConfirmBusy}}
                {{on "click" this.closeConfirmModal}}
              >
                Volver
              </button>
              <button
                type="button"
                class="{{if this.confirmState.danger 'boton-primario btn-peligro-confirm' 'boton-primario'}}"
                disabled={{this.isConfirmBusy}}
                {{on "click" this.acceptConfirmModal}}
              >
                {{if this.isConfirmBusy "Procesando..." (if this.confirmState.confirmLabel this.confirmState.confirmLabel "Confirmar")}}
              </button>
            </div>
          </div>
        </div>
      {{/if}}
    </div>
  </template>
}
