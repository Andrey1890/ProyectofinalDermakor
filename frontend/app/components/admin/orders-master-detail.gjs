import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { array, fn } from '@ember/helper';
import {
  formatMoney,
  isValidEcuadorId,
  isValidPhone,
  sanitizeInput,
} from 'dermakor-ember/utils/dermakor';

function isEq(a, b) {
  return String(a ?? '') === String(b ?? '');
}

function draftQtyVal(drafts, idProd, fallback) {
  if (drafts && drafts[idProd] !== undefined) return drafts[idProd];
  return String(fallback ?? 1);
}

function isCanCancel(estado) {
  return estado === 'PENDIENTE' || estado === 'PAGADO';
}

function orderBadgeClass(estado) {
  const st = String(estado || '').toUpperCase();
  if (st === 'PAGADO') return 'badge-estado-pagado';
  if (st === 'CANCELADO' || st === 'ANULADO') return 'badge-estado-cancelado';
  return 'badge-estado-pendiente';
}

function fmtDate(iso) {
  if (!iso) return '—';
  return String(iso).slice(0, 10);
}

export default class OrdersMasterDetail extends Component {
  @service api;

  @tracked orders = [];
  @tracked clientes = [];
  @tracked sedes = [];
  @tracked isLoading = false;
  @tracked busyOrderId = '';
  @tracked busyDetailKey = '';

  @tracked statusFilter = 'TODOS';
  @tracked searchQuery = '';

  // Master-Detail seleccion
  @tracked selectedOrderId = '';
  @tracked editDireccion = '';
  @tracked editSedeId = 'SED0000001';
  @tracked addProdId = '';
  @tracked addQty = '1';
  @tracked lineQtyDrafts = {};

  // Modal Registrar Pedido (Cabecera + Multi-line)
  @tracked createModalOpen = false;
  @tracked isSavingOrder = false;
  @tracked createError = '';
  @tracked selectedClienteId = '';
  @tracked cliNombre = '';
  @tracked cliCedula = '';
  @tracked cliCorreo = '';
  @tracked cliTelefono = '0990000000';
  @tracked cliDireccion = 'Quito, Ecuador';
  @tracked ventaSedeId = 'SED0000001';
  @tracked ventaEstado = 'PAGADO';
  @tracked newLines = [];
  @tracked linesTick = 0;

  constructor() {
    super(...arguments);
    this.loadAll();
  }

  get totalOrdersCount() {
    return this.orders.length;
  }

  get pendingOrdersCount() {
    return this.orders.filter((o) => o.estado === 'PENDIENTE').length;
  }

  get paidOrdersCount() {
    return this.orders.filter((o) => o.estado === 'PAGADO').length;
  }

  get totalFacturado() {
    return this.orders
      .filter((o) => o.estado === 'PAGADO')
      .reduce((acc, o) => acc + Number(o.total || 0), 0);
  }

  get filteredOrders() {
    const st = this.statusFilter;
    const q = this.searchQuery.trim().toLowerCase();
    return this.orders.filter((o) => {
      if (st !== 'TODOS' && o.estado !== st) return false;
      if (!q) return true;
      const hay =
        `${o.ped_numero || ''} ${o.id_pedido || ''} ${o.cliente || ''} ${o.identificacion || ''} ${o.fac_numero || ''}`.toLowerCase();
      return hay.includes(q);
    });
  }

  get selectedOrder() {
    return this.orders.find((o) => o.id_pedido === this.selectedOrderId) || null;
  }

  get isSelectedEditable() {
    return this.selectedOrder?.estado === 'PENDIENTE';
  }

  get newOrderTotals() {
    void this.linesTick;
    let sub = 0;
    for (const l of this.newLines) {
      const prod = (this.args.products || []).find(
        (p) => p.id_producto_db === l.id_producto
      );
      const qty = Number.parseInt(String(l.cantidad || '0'), 10) || 0;
      const price = Number(prod?.precio || 0);
      sub += qty * price;
    }
    const iva = Number((sub * 0.15).toFixed(2));
    return {
      subtotal: Number(sub.toFixed(2)),
      iva,
      total: Number((sub + iva).toFixed(2)),
    };
  }

  loadAll = async () => {
    this.isLoading = true;
    try {
      const [ordRes, cliRes, sedRes] = await Promise.all([
        this.api.request('/api/pedidos?limit=100'),
        this.api.request('/api/v1/clientes?raw=true').catch(() => []),
        this.api.request('/api/v1/sedes?raw=true').catch(() => []),
      ]);
      const rawOrders = Array.isArray(ordRes) ? ordRes : ordRes?.data || [];
      this.orders = rawOrders.map((o) => ({
        ...o,
        estado: String(o.estado || 'PENDIENTE').toUpperCase(),
      }));
      this.clientes = Array.isArray(cliRes) ? cliRes : cliRes?.data || [];
      this.sedes = Array.isArray(sedRes) ? sedRes : sedRes?.data || [];

      if (!this.addProdId && this.args.products?.[0]) {
        this.addProdId = this.args.products[0].id_producto_db;
      }
      if (this.selectedOrderId) {
        this._syncSelectedOrderDrafts();
      }
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al cargar pedidos de clientes.',
        false
      );
    } finally {
      this.isLoading = false;
    }
  };

  _syncSelectedOrderDrafts() {
    const ord = this.selectedOrder;
    if (!ord) return;
    this.editDireccion = ord.direccion_entrega || '';
    this.editSedeId = ord.id_sede || this.sedes[0]?.id_sede || 'SED0000001';
    const next = {};
    for (const d of ord.detalles || []) {
      next[d.id_producto] = String(d.cantidad || 1);
    }
    this.lineQtyDrafts = next;
  }

  setStatusFilter = (st) => {
    this.statusFilter = st;
  };

  updateSearch = (event) => {
    this.searchQuery = event.target.value;
  };

  updateField = (field, event) => {
    this[field] = event.target.value;
    this.createError = '';
  };

  selectOrder = (order) => {
    this.selectedOrderId = order.id_pedido;
    this._syncSelectedOrderDrafts();
  };

  closeDetail = () => {
    this.selectedOrderId = '';
  };

  updateLineQtyDraft = (idProducto, event) => {
    this.lineQtyDrafts = {
      ...this.lineQtyDrafts,
      [idProducto]: event.target.value,
    };
  };

  approveOrder = async (order) => {
    if (order.estado !== 'PENDIENTE' || this.busyOrderId) return;
    this.busyOrderId = order.id_pedido;
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(order.id_pedido)}/aprobar`,
        { method: 'POST', body: {} }
      );
      this.args.onNotify?.(
        `Pedido ${order.ped_numero} aprobado, facturado y publicado como PAGADO.`,
        true
      );
      await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'No se pudo aprobar el pedido.',
        false
      );
    } finally {
      this.busyOrderId = '';
    }
  };

  cancelOrder = (order) => {
    if (!isCanCancel(order.estado) || this.busyOrderId) return;
    this.args.onConfirm?.({
      title: 'Cancelar pedido y devolver stock FEFO',
      message: `¿Confirmas anular el pedido ${order.ped_numero} de ${order.cliente || order.userId}? Se devolverán las unidades reservadas/despachadas a sus lotes FEFO.`,
      confirmLabel: 'Sí, cancelar pedido',
      danger: true,
      onAccept: async () => {
        this.busyOrderId = order.id_pedido;
        try {
          await this.api.request(
            `/api/pedidos/${encodeURIComponent(order.id_pedido)}/cancelar`,
            {
              method: 'POST',
              body: { motivo: 'Cancelado desde Panel Admin Ember' },
            }
          );
          this.args.onNotify?.(
            `Pedido ${order.ped_numero} cancelado y stock revertido en catálogo.`,
            true
          );
          await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
        } catch (err) {
          this.args.onNotify?.(
            err?.message || 'No se pudo cancelar el pedido.',
            false
          );
        } finally {
          this.busyOrderId = '';
        }
      },
    });
  };

  saveOrderHeader = async (event) => {
    event.preventDefault();
    if (!this.selectedOrder || !this.isSelectedEditable) return;
    this.busyDetailKey = 'header';
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(this.selectedOrder.id_pedido)}`,
        {
          method: 'PUT',
          body: {
            ped_direccion_entrega: sanitizeInput(this.editDireccion).slice(0, 150),
            id_sede: this.editSedeId,
          },
        }
      );
      this.args.onNotify?.(
        `Cabecera de ${this.selectedOrder.ped_numero} actualizada.`,
        true
      );
      await this.loadAll();
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al actualizar cabecera del pedido.',
        false
      );
    } finally {
      this.busyDetailKey = '';
    }
  };

  saveOrderLineQty = async (idProducto) => {
    if (!this.selectedOrder || !this.isSelectedEditable) return;
    const cantidad = Number.parseInt(
      String(this.lineQtyDrafts[idProducto] || '0'),
      10
    );
    if (!Number.isInteger(cantidad) || cantidad <= 0) {
      this.args.onNotify?.('La cantidad debe ser un entero mayor a 0.', false);
      return;
    }
    this.busyDetailKey = `line-${idProducto}`;
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(this.selectedOrder.id_pedido)}/detalle/${encodeURIComponent(idProducto)}`,
        { method: 'PUT', body: { cantidad } }
      );
      this.args.onNotify?.(
        'Cantidad modificada en el detalle, stock FEFO y totales recalculados.',
        true
      );
      await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'No se pudo actualizar la cantidad del detalle.',
        false
      );
    } finally {
      this.busyDetailKey = '';
    }
  };

  removeOrderLine = (line) => {
    if (!this.selectedOrder || !this.isSelectedEditable) return;
    this.args.onConfirm?.({
      title: 'Quitar producto del pedido',
      message: `¿Quitar "${line.productoNombre}" (${line.cantidad} uds.) del pedido ${this.selectedOrder.ped_numero}? Se liberará su stock reservado.`,
      confirmLabel: 'Sí, quitar producto',
      danger: true,
      onAccept: async () => {
        this.busyDetailKey = `del-${line.id_producto}`;
        try {
          await this.api.request(
            `/api/pedidos/${encodeURIComponent(this.selectedOrder.id_pedido)}/detalle/${encodeURIComponent(line.id_producto)}`,
            { method: 'DELETE' }
          );
          this.args.onNotify?.(
            'Producto retirado del pedido y stock liberado al catálogo.',
            true
          );
          await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
        } catch (err) {
          this.args.onNotify?.(
            err?.message || 'No se pudo quitar la línea del pedido.',
            false
          );
        } finally {
          this.busyDetailKey = '';
        }
      },
    });
  };

  addOrderLine = async (event) => {
    event.preventDefault();
    if (!this.selectedOrder || !this.isSelectedEditable || !this.addProdId) {
      return;
    }
    const cantidad = Number.parseInt(String(this.addQty || '1'), 10);
    if (!Number.isInteger(cantidad) || cantidad <= 0) {
      this.args.onNotify?.('Ingresa una cantidad válida > 0.', false);
      return;
    }

    this.busyDetailKey = 'add-line';
    try {
      await this.api.request(
        `/api/pedidos/${encodeURIComponent(this.selectedOrder.id_pedido)}/detalle`,
        {
          method: 'POST',
          body: { id_producto: this.addProdId, cantidad },
        }
      );
      this.args.onNotify?.(
        'Producto añadido al pedido y totales actualizados.',
        true
      );
      await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'No se pudo agregar el producto al pedido.',
        false
      );
    } finally {
      this.busyDetailKey = '';
    }
  };

  // --- Modal Crear Pedido (Cabecera + Multi-Detalle) ---
  openCreateModal = () => {
    const firstProd = (this.args.products || []).find(
      (p) => Number(p.stock || 0) > 0
    ) || this.args.products?.[0];
    this.selectedClienteId = '';
    this.cliNombre = '';
    this.cliCedula = '';
    this.cliCorreo = '';
    this.cliTelefono = '0990000000';
    this.cliDireccion = 'Av. República E1-136 y Atahualpa, Quito';
    this.ventaSedeId = this.sedes[0]?.id_sede || 'SED0000001';
    this.ventaEstado = 'PAGADO';
    this.newLines = firstProd
      ? [{ uid: 1, id_producto: firstProd.id_producto_db, cantidad: '1' }]
      : [];
    this.createError = '';
    this.createModalOpen = true;
  };

  closeCreateModal = () => {
    if (this.isSavingOrder) return;
    this.createModalOpen = false;
  };

  onPickExistingClient = (event) => {
    const idCli = event.target.value;
    this.selectedClienteId = idCli;
    const hit = this.clientes.find((c) => c.id_cliente === idCli);
    if (hit) {
      this.cliNombre = `${hit.cli_nombres || ''} ${hit.cli_apellidos || ''}`.trim();
      this.cliCedula = hit.cli_ci_ruc || '';
      this.cliTelefono = hit.cli_telefono || '0990000000';
      this.cliDireccion = hit.cli_direccion || 'Quito, Ecuador';
      if (!this.cliCorreo) {
        this.cliCorreo = `cliente.${String(hit.id_cliente || '').toLowerCase()}@dermakor.com`;
      }
    }
  };

  addNewOrderLine = () => {
    const firstProd = this.args.products?.[0];
    if (!firstProd) return;
    this.newLines = [
      ...this.newLines,
      {
        uid: Date.now() + Math.random(),
        id_producto: firstProd.id_producto_db,
        cantidad: '1',
      },
    ];
  };

  removeNewOrderLine = (uid) => {
    if (this.newLines.length <= 1) return;
    this.newLines = this.newLines.filter((l) => l.uid !== uid);
  };

  updateNewOrderLine = (uid, field, event) => {
    const val = event.target.value;
    if (field === 'id_producto') {
      this.newLines = this.newLines.map((l) =>
        l.uid === uid ? { ...l, id_producto: val } : l
      );
      return;
    }
    const line = this.newLines.find((l) => l.uid === uid);
    if (line) {
      line[field] = val;
      this.linesTick += 1;
    }
  };

  submitCreateOrder = async (event) => {
    event.preventDefault();
    this.createError = '';

    const nombre = sanitizeInput(this.cliNombre);
    const cedula = String(this.cliCedula || '').replace(/\D/g, '');
    const correo = sanitizeInput(this.cliCorreo).toLowerCase();
    const telefono = sanitizeInput(this.cliTelefono);
    const direccion = sanitizeInput(this.cliDireccion) || 'Quito, Ecuador';

    if (nombre.length < 3) {
      this.createError = 'Ingresa el nombre completo del cliente.';
      return;
    }
    if (!isValidEcuadorId(cedula)) {
      this.createError = 'La Cédula (10 dígitos) o RUC (13 dígitos) no es válida.';
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(correo)) {
      this.createError = 'Ingresa un correo electrónico válido del cliente.';
      return;
    }
    if (!isValidPhone(telefono)) {
      this.createError = 'El teléfono debe tener 9 o 10 dígitos.';
      return;
    }

    const items = [];
    for (const l of this.newLines) {
      const qty = Number.parseInt(String(l.cantidad || '0'), 10);
      if (!l.id_producto || !Number.isInteger(qty) || qty <= 0) {
        this.createError = 'Verifica que cada línea tenga producto y cantidad > 0.';
        return;
      }
      items.push({ id_producto: l.id_producto, cantidad: qty });
    }

    this.isSavingOrder = true;
    try {
      const res = await this.api.request('/api/v1/inventario/ventas', {
        method: 'POST',
        body: {
          cliente_nombre: nombre,
          cliente_cedula: cedula,
          cliente_correo: correo,
          cliente_telefono: telefono,
          direccion,
          id_sede: this.ventaSedeId || 'SED0000001',
          estado_inicial: this.ventaEstado || 'PAGADO',
          items,
        },
      });
      const pedNum = res?.ped_numero || res?.id_pedido || '';
      const pedId = res?.id_pedido || '';
      this.createModalOpen = false;
      this.args.onNotify?.(
        `Pedido ${pedNum} registrado y publicado en estado ${this.ventaEstado} (${formatMoney(res?.total)}).`,
        true
      );
      if (pedId) this.selectedOrderId = pedId;
      await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.createError =
        err?.message || 'Error al registrar el pedido en Supabase.';
    } finally {
      this.isSavingOrder = false;
    }
  };

  <template>
    <section aria-label="Pedidos Cabecera y Detalle">
      <div class="admin-toolbar">
        <div class="admin-toolbar-left">
          <h2 class="titulo-seccion-form u-m-0">
            Pedidos y Ventas (Cabecera → Detalle → Aprobación / Factura)
          </h2>
          <p class="u-s-483e42 u-m-0">
            Paso 4: registra pedidos multi-producto, explora sus cabeceras y edita o aprueba el detalle publicado.
          </p>
        </div>
        <div class="admin-toolbar-actions">
          <button
            type="button"
            class="boton-secundario"
            disabled={{this.isLoading}}
            {{on "click" this.loadAll}}
          >
            {{if this.isLoading "Actualizando..." "↻ Recargar"}}
          </button>
          <button
            type="button"
            id="btn-nuevo-pedido-admin"
            class="boton-primario"
            {{on "click" this.openCreateModal}}
          >
            + Registrar Nuevo Pedido
          </button>
        </div>
      </div>

      <div class="admin-resumen-grid">
        <div class="admin-resumen-card">
          <span class="admin-resumen-label">Total Pedidos</span>
          <span class="admin-resumen-value">{{this.totalOrdersCount}}</span>
        </div>
        <div class="admin-resumen-card por-vencer">
          <span class="admin-resumen-label">Pendientes (Editables)</span>
          <span class="admin-resumen-value">{{this.pendingOrdersCount}}</span>
        </div>
        <div class="admin-resumen-card vigente">
          <span class="admin-resumen-label">Pagados / Publicados</span>
          <span class="admin-resumen-value">{{this.paidOrdersCount}}</span>
        </div>
        <div class="admin-resumen-card">
          <span class="admin-resumen-label">Ventas Confirmadas</span>
          <span class="admin-resumen-value">{{formatMoney this.totalFacturado}}</span>
        </div>
      </div>

      <div class="admin-filter-row dual">
        <div class="admin-pills-group" role="group" aria-label="Filtrar pedidos por estado">
          {{#each (array "TODOS" "PENDIENTE" "PAGADO" "CANCELADO") as |st|}}
            <button
              type="button"
              class="admin-pill-filter {{if (isEq this.statusFilter st) 'activo'}}"
              {{on "click" (fn this.setStatusFilter st)}}
            >
              {{st}}
            </button>
          {{/each}}
        </div>
        <div>
          <label for="filtro-pedidos-q" class="sr-only">Buscar pedidos</label>
          <input
            id="filtro-pedidos-q"
            type="text"
            class="campo-control"
            placeholder="Buscar por pedido PED, cliente, C.I./RUC o factura..."
            value={{this.searchQuery}}
            {{on "input" this.updateSearch}}
          />
        </div>
      </div>

      <div class="tabla-admin-wrap u-mb-20">
        <table class="tabla-admin">
          <thead>
            <tr>
              <th>Pedido #</th>
              <th>Cliente</th>
              <th>C.I./RUC</th>
              <th>Fecha</th>
              <th>Ítems</th>
              <th>Total</th>
              <th>Estado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {{#if this.isLoading}}
              <tr>
                <td colspan="8" class="u-text-center u-col-muted">Cargando cabeceras de pedidos...</td>
              </tr>
            {{else if this.filteredOrders.length}}
              {{#each this.filteredOrders as |o|}}
                <tr class={{if (isEq this.selectedOrderId o.id_pedido) "fila-seleccionada"}}>
                  <td>
                    <strong>{{if o.ped_numero o.ped_numero o.id_pedido}}</strong>
                    <div class="u-s-483e42"><code>{{o.id_pedido}}</code></div>
                  </td>
                  <td>{{if o.cliente o.cliente o.userId}}</td>
                  <td>{{if o.identificacion o.identificacion "—"}}</td>
                  <td>{{fmtDate o.createdAt}}</td>
                  <td>{{o.detalles.length}}</td>
                  <td><strong>{{formatMoney o.total}}</strong></td>
                  <td>
                    <span class="badge-estado {{orderBadgeClass o.estado}}">
                      {{o.estado}}
                    </span>
                  </td>
                  <td>
                    <div class="u-flex-gap-6">
                      <button
                        type="button"
                        class="btn-accion-sm btn-accion-primario"
                        {{on "click" (fn this.selectOrder o)}}
                      >
                        📋 Ver / Editar Detalle
                      </button>
                      {{#if (isEq o.estado "PENDIENTE")}}
                        <button
                          type="button"
                          class="btn-accion-sm"
                          disabled={{isEq this.busyOrderId o.id_pedido}}
                          {{on "click" (fn this.approveOrder o)}}
                        >
                          {{if (isEq this.busyOrderId o.id_pedido) "Aprobando..." "✓ Aprobar"}}
                        </button>
                      {{/if}}
                      {{#if (isCanCancel o.estado)}}
                        <button
                          type="button"
                          class="btn-accion-sm peligro"
                          disabled={{isEq this.busyOrderId o.id_pedido}}
                          {{on "click" (fn this.cancelOrder o)}}
                        >
                          {{if (isEq this.busyOrderId o.id_pedido) "Anulando..." "Cancelar"}}
                        </button>
                      {{/if}}
                    </div>
                  </td>
                </tr>
              {{/each}}
            {{else}}
              <tr>
                <td colspan="8" class="u-text-center u-col-muted">
                  No hay pedidos registrados para este filtro.
                </td>
              </tr>
            {{/if}}
          </tbody>
        </table>
      </div>

      {{#if this.selectedOrder}}
        <div class="detail-drawer-card" id="panel-detalle-pedido">
          <div class="admin-toolbar">
            <div>
              <span class="u-s-a37bd3">DETALLE DE PEDIDO SELECCIONADO</span>
              <h3 class="u-m-0">
                Pedido {{this.selectedOrder.ped_numero}} ({{this.selectedOrder.id_pedido}})
                <span class="badge-estado {{orderBadgeClass this.selectedOrder.estado}}">
                  {{this.selectedOrder.estado}}
                </span>
              </h3>
              <p class="u-s-483e42 u-m-0">
                Cliente: <strong>{{if this.selectedOrder.cliente this.selectedOrder.cliente this.selectedOrder.userId}}</strong>
                · C.I./RUC: <strong>{{if this.selectedOrder.identificacion this.selectedOrder.identificacion "—"}}</strong>
                · Factura: <strong>{{if this.selectedOrder.fac_numero this.selectedOrder.fac_numero "Pendiente"}}</strong>
                · Despacho: <code>{{if this.selectedOrder.osa_estado this.selectedOrder.osa_estado "—"}}</code>
              </p>
            </div>
            <div class="admin-toolbar-actions">
              {{#if this.isSelectedEditable}}
                <button
                  type="button"
                  class="boton-primario"
                  disabled={{isEq this.busyOrderId this.selectedOrder.id_pedido}}
                  {{on "click" (fn this.approveOrder this.selectedOrder)}}
                >
                  {{if (isEq this.busyOrderId this.selectedOrder.id_pedido) "Aprobando..." "✓ Aprobar y Facturar"}}
                </button>
              {{/if}}
              {{#if (isCanCancel this.selectedOrder.estado)}}
                <button
                  type="button"
                  class="boton-secundario peligro"
                  disabled={{isEq this.busyOrderId this.selectedOrder.id_pedido}}
                  {{on "click" (fn this.cancelOrder this.selectedOrder)}}
                >
                  Cancelar Pedido
                </button>
              {{/if}}
              <button type="button" class="boton-secundario" {{on "click" this.closeDetail}}>
                Cerrar detalle
              </button>
            </div>
          </div>

          <div class="admin-resumen-grid">
            <div class="admin-resumen-card">
              <span class="admin-resumen-label">Subtotal</span>
              <span class="admin-resumen-value">{{formatMoney this.selectedOrder.subtotal}}</span>
            </div>
            <div class="admin-resumen-card">
              <span class="admin-resumen-label">Descuento</span>
              <span class="admin-resumen-value">-{{formatMoney this.selectedOrder.descuento}}</span>
            </div>
            <div class="admin-resumen-card">
              <span class="admin-resumen-label">IVA (15%)</span>
              <span class="admin-resumen-value">{{formatMoney this.selectedOrder.iva}}</span>
            </div>
            <div class="admin-resumen-card vigente">
              <span class="admin-resumen-label">Total Factura</span>
              <span class="admin-resumen-value">{{formatMoney this.selectedOrder.total}}</span>
            </div>
          </div>

          {{#if this.isSelectedEditable}}
            <form class="detail-subbox u-mb-14" {{on "submit" this.saveOrderHeader}}>
              <h4 class="u-m-0-0-10">Editar Cabecera del Pedido (Estado PENDIENTE)</h4>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="ed-ped-dir">Dirección de entrega</label>
                  <input
                    id="ed-ped-dir"
                    type="text"
                    class="campo-control"
                    value={{this.editDireccion}}
                    {{on "input" (fn this.updateField "editDireccion")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="ed-ped-sede">Sede asignada</label>
                  <select
                    id="ed-ped-sede"
                    class="campo-control"
                    value={{this.editSedeId}}
                    {{on "change" (fn this.updateField "editSedeId")}}
                  >
                    {{#each this.sedes as |s|}}
                      <option value={{s.id_sede}} selected={{isEq s.id_sede this.editSedeId}}>{{s.sed_nombre}}</option>
                    {{/each}}
                  </select>
                </div>
              </div>
              <button
                type="submit"
                class="boton-secundario"
                disabled={{isEq this.busyDetailKey "header"}}
              >
                {{if (isEq this.busyDetailKey "header") "Guardando..." "Guardar Cabecera"}}
              </button>
            </form>
          {{else}}
            <div class="admin-info-banner u-mb-14">
              Este pedido está en estado <strong>{{this.selectedOrder.estado}}</strong>. Las cantidades del detalle quedan bloqueadas para preservar la integridad contable y fiscal.
            </div>
          {{/if}}

          <h4 class="u-mb-8">Productos del Pedido (PedidoDetalle)</h4>
          <div class="tabla-admin-wrap u-mb-14">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Producto</th>
                  <th>Precio Unit.</th>
                  <th>Cantidad</th>
                  <th>Subtotal</th>
                  {{#if this.isSelectedEditable}}
                    <th>Acciones</th>
                  {{/if}}
                </tr>
              </thead>
              <tbody>
                {{#each this.selectedOrder.detalles key="id_producto" as |line|}}
                  <tr>
                    <td>
                      <strong>{{line.productoNombre}}</strong>
                      <div class="u-s-483e42"><code>{{line.id_producto}}</code></div>
                    </td>
                    <td>{{formatMoney line.precioUnitario}}</td>
                    <td>
                      {{#if this.isSelectedEditable}}
                        <label for="oqty-{{line.id_producto}}" class="sr-only">Cantidad</label>
                        <input
                          id="oqty-{{line.id_producto}}"
                          type="number"
                          min="1"
                          class="campo-control input-compact"
                          value={{draftQtyVal this.lineQtyDrafts line.id_producto line.cantidad}}
                          {{on "input" (fn this.updateLineQtyDraft line.id_producto)}}
                        />
                      {{else}}
                        {{line.cantidad}}
                      {{/if}}
                    </td>
                    <td><strong>{{formatMoney line.subtotal}}</strong></td>
                    {{#if this.isSelectedEditable}}
                      <td>
                        <div class="u-flex-gap-6">
                          <button
                            type="button"
                            class="btn-accion-sm btn-accion-primario"
                            {{on "click" (fn this.saveOrderLineQty line.id_producto)}}
                          >
                            Guardar cant.
                          </button>
                          <button
                            type="button"
                            class="btn-accion-sm peligro"
                            {{on "click" (fn this.removeOrderLine line)}}
                          >
                            Quitar
                          </button>
                        </div>
                      </td>
                    {{/if}}
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>

          {{#if this.isSelectedEditable}}
            <form class="detail-subbox" {{on "submit" this.addOrderLine}}>
              <h4 class="u-m-0-0-10">+ Agregar Producto al Pedido (Reserva FEFO Automática)</h4>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="add-ped-prod">Producto disponible</label>
                  <select
                    id="add-ped-prod"
                    class="campo-control"
                    value={{this.addProdId}}
                    {{on "change" (fn this.updateField "addProdId")}}
                  >
                    {{#each @products as |p|}}
                      <option value={{p.id_producto_db}} selected={{isEq p.id_producto_db this.addProdId}}>
                        {{p.nombre}} (Disp: {{p.stock}}) — {{formatMoney p.precio}}
                      </option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="add-ped-qty">Cantidad</label>
                  <input
                    id="add-ped-qty"
                    type="number"
                    min="1"
                    class="campo-control"
                    value={{this.addQty}}
                    {{on "input" (fn this.updateField "addQty")}}
                  />
                </div>
              </div>
              <button
                type="submit"
                class="boton-primario"
                disabled={{isEq this.busyDetailKey "add-line"}}
              >
                {{if (isEq this.busyDetailKey "add-line") "Agregando..." "+ Agregar Producto al Pedido"}}
              </button>
            </form>
          {{/if}}
        </div>
      {{/if}}

      {{#if this.createModalOpen}}
        <div class="admin-modal-backdrop" role="presentation">
          <div
            class="admin-modal-dialog wide"
            role="dialog"
            aria-modal="true"
            aria-labelledby="titulo-modal-nuevo-pedido"
          >
            <div class="admin-modal-header">
              <h3 id="titulo-modal-nuevo-pedido" class="u-m-0">
                Registrar y Publicar Nuevo Pedido (Cabecera + Productos)
              </h3>
              <button
                type="button"
                class="btn-accion-sm"
                aria-label="Cerrar modal"
                {{on "click" this.closeCreateModal}}
              >
                ✕
              </button>
            </div>

            {{#if this.createError}}
              <div class="admin-alert-err u-mb-12" role="alert">
                {{this.createError}}
              </div>
            {{/if}}

            <form {{on "submit" this.submitCreateOrder}}>
              <div class="campo-grupo">
                <label class="campo-etiqueta" for="nped-cli-select">Autocompletar con cliente existente (opcional)</label>
                <select
                  id="nped-cli-select"
                  class="campo-control"
                  value={{this.selectedClienteId}}
                  {{on "change" this.onPickExistingClient}}
                >
                  <option value="" selected={{isEq "" this.selectedClienteId}}>— Ingresar nuevo cliente manualmente —</option>
                  {{#each this.clientes as |c|}}
                    <option value={{c.id_cliente}} selected={{isEq c.id_cliente this.selectedClienteId}}>
                      {{c.cli_nombres}} {{c.cli_apellidos}} — CI/RUC: {{c.cli_ci_ruc}}
                    </option>
                  {{/each}}
                </select>
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-nombre">Nombre del cliente *</label>
                  <input
                    id="nped-nombre"
                    type="text"
                    class="campo-control"
                    placeholder="María Fernanda López"
                    value={{this.cliNombre}}
                    required
                    {{on "input" (fn this.updateField "cliNombre")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-ci">Cédula / RUC *</label>
                  <input
                    id="nped-ci"
                    type="text"
                    class="campo-control"
                    inputmode="numeric"
                    maxlength="13"
                    placeholder="1718293849"
                    value={{this.cliCedula}}
                    required
                    {{on "input" (fn this.updateField "cliCedula")}}
                  />
                </div>
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-correo">Correo electrónico *</label>
                  <input
                    id="nped-correo"
                    type="email"
                    class="campo-control"
                    placeholder="cliente@correo.com"
                    value={{this.cliCorreo}}
                    required
                    {{on "input" (fn this.updateField "cliCorreo")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-tel">Teléfono *</label>
                  <input
                    id="nped-tel"
                    type="text"
                    class="campo-control"
                    placeholder="0996096996"
                    value={{this.cliTelefono}}
                    required
                    {{on "input" (fn this.updateField "cliTelefono")}}
                  />
                </div>
              </div>

              <div class="fila-formulario tres">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-dir">Dirección de entrega</label>
                  <input
                    id="nped-dir"
                    type="text"
                    class="campo-control"
                    value={{this.cliDireccion}}
                    {{on "input" (fn this.updateField "cliDireccion")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-sede">Sede despacho</label>
                  <select
                    id="nped-sede"
                    class="campo-control"
                    value={{this.ventaSedeId}}
                    {{on "change" (fn this.updateField "ventaSedeId")}}
                  >
                    {{#each this.sedes as |s|}}
                      <option value={{s.id_sede}} selected={{isEq s.id_sede this.ventaSedeId}}>{{s.sed_nombre}}</option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="nped-est">Estado de publicación *</label>
                  <select
                    id="nped-est"
                    class="campo-control"
                    value={{this.ventaEstado}}
                    {{on "change" (fn this.updateField "ventaEstado")}}
                  >
                    <option value="PAGADO" selected={{isEq "PAGADO" this.ventaEstado}}>PAGADO (Venta directa publicada + Factura SRI)</option>
                    <option value="PENDIENTE" selected={{isEq "PENDIENTE" this.ventaEstado}}>PENDIENTE (Reserva editable en bodega)</option>
                  </select>
                </div>
              </div>

              <div class="campo-label-row u-mb-8">
                <strong>Detalle de productos solicitados</strong>
                <button
                  type="button"
                  class="btn-accion-sm btn-accion-primario"
                  {{on "click" this.addNewOrderLine}}
                >
                  + Agregar producto
                </button>
              </div>

              {{#each this.newLines key="uid" as |line idx|}}
                <div class="linea-dinamica-row">
                  <div>
                    <label for="nped-p-{{idx}}" class="sr-only">Producto</label>
                    <select
                      id="nped-p-{{idx}}"
                      class="campo-control"
                      value={{line.id_producto}}
                      {{on "change" (fn this.updateNewOrderLine line.uid "id_producto")}}
                    >
                      {{#each @products as |p|}}
                        <option value={{p.id_producto_db}} selected={{isEq p.id_producto_db line.id_producto}}>
                          {{p.nombre}} (Disp: {{p.stock}}) — {{formatMoney p.precio}}
                        </option>
                      {{/each}}
                    </select>
                  </div>
                  <div>
                    <label for="nped-q-{{idx}}" class="sr-only">Cantidad</label>
                    <input
                      id="nped-q-{{idx}}"
                      type="number"
                      min="1"
                      class="campo-control"
                      value={{line.cantidad}}
                      {{on "input" (fn this.updateNewOrderLine line.uid "cantidad")}}
                    />
                  </div>
                  <button
                    type="button"
                    class="btn-accion-sm peligro"
                    {{on "click" (fn this.removeNewOrderLine line.uid)}}
                  >
                    Quitar
                  </button>
                </div>
              {{/each}}

              <div class="u-text-right u-mt-12 u-mb-12">
                Subtotal: <strong>{{formatMoney this.newOrderTotals.subtotal}}</strong> · IVA 15%: <strong>{{formatMoney this.newOrderTotals.iva}}</strong> · Total a Publicar: <strong>{{formatMoney this.newOrderTotals.total}}</strong>
              </div>

              <div class="admin-modal-footer">
                <button
                  type="button"
                  class="boton-secundario"
                  disabled={{this.isSavingOrder}}
                  {{on "click" this.closeCreateModal}}
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  class="boton-primario"
                  disabled={{this.isSavingOrder}}
                >
                  {{if this.isSavingOrder "Publicando Pedido..." "Registrar y Publicar Pedido"}}
                </button>
              </div>
            </form>
          </div>
        </div>
      {{/if}}
    </section>
  </template>
}
