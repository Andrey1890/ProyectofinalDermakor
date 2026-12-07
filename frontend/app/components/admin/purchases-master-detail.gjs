import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { array, fn } from '@ember/helper';
import { formatMoney } from 'dermakor-ember/utils/dermakor';

function isEq(a, b) {
  return String(a ?? '') === String(b ?? '');
}

function draftVal(drafts, idProd, field, fallback) {
  const entry = drafts && drafts[idProd];
  if (entry && entry[field] !== undefined) return entry[field];
  return String(fallback ?? '');
}

function compraBadgeClass(estado) {
  const st = String(estado || '').toUpperCase();
  if (st === 'RECIBIDA') return 'badge-estado-recibida';
  if (st === 'ANULADA') return 'badge-estado-cancelado';
  return 'badge-estado-pendiente';
}

function defaultDates() {
  const now = new Date();
  const fab = now.toISOString().slice(0, 10);
  const cad = new Date(now.getTime() + 540 * 86400000).toISOString().slice(0, 10);
  return { fab, cad };
}

function fmtDate(iso) {
  if (!iso) return '—';
  return String(iso).slice(0, 10);
}

export default class PurchasesMasterDetail extends Component {
  @service api;

  @tracked compras = [];
  @tracked proveedores = [];
  @tracked sedes = [];
  @tracked empleados = [];
  @tracked isLoading = false;
  @tracked busyId = '';
  @tracked statusFilter = 'TODOS';
  @tracked searchQuery = '';

  // Master-Detail seleccion
  @tracked selectedCompraId = '';
  @tracked headerEditProveedor = '';
  @tracked headerEditSede = '';
  @tracked addProdId = '';
  @tracked addQty = '10';
  @tracked addCost = '12.00';
  @tracked lineDrafts = {};

  // Recepcion a Bodega FEFO
  @tracked showRecepcionForm = false;
  @tracked recepEmpleadoId = '';
  @tracked recepObs = 'Recepción conforme en bodega';
  @tracked recepLots = [];

  // Modal Nueva Orden de Compra
  @tracked createModalOpen = false;
  @tracked isSavingCreate = false;
  @tracked createError = '';
  @tracked newProveedorId = '';
  @tracked newSedeId = '';
  @tracked newLines = [];
  @tracked linesTick = 0;

  constructor() {
    super(...arguments);
    this.loadAll();
  }

  get totalCompras() {
    return this.compras.length;
  }

  get pendientesCount() {
    return this.compras.filter((c) => c.com_estado === 'PENDIENTE').length;
  }

  get recibidasCount() {
    return this.compras.filter((c) => c.com_estado === 'RECIBIDA').length;
  }

  get inversionTotal() {
    return this.compras
      .filter((c) => c.com_estado !== 'ANULADA')
      .reduce((acc, c) => acc + Number(c.com_total || 0), 0);
  }

  get filteredCompras() {
    const st = this.statusFilter;
    const q = this.searchQuery.trim().toLowerCase();
    return this.compras.filter((c) => {
      if (st !== 'TODOS' && c.com_estado !== st) return false;
      if (!q) return true;
      const hay =
        `${c.com_numero || ''} ${c.id_compra || ''} ${c.proveedor_nombre || ''} ${c.proveedor_ruc || ''} ${c.sede_nombre || ''}`.toLowerCase();
      return hay.includes(q);
    });
  }

  get selectedCompra() {
    return (
      this.compras.find((c) => c.id_compra === this.selectedCompraId) || null
    );
  }

  get isSelectedPendiente() {
    return this.selectedCompra?.com_estado === 'PENDIENTE';
  }

  get newOrderTotal() {
    void this.linesTick;
    return this.newLines.reduce(
      (acc, l) =>
        acc +
        Number(l.cantidad || 0) * Number(l.costo_unit || 0),
      0
    );
  }

  loadAll = async () => {
    this.isLoading = true;
    try {
      const [compRes, provRes, sedeRes, empRes] = await Promise.all([
        this._fetchComprasConDetalle(),
        this.api.request('/api/v1/proveedores?raw=true').catch(() => []),
        this.api.request('/api/v1/sedes?raw=true').catch(() => []),
        this.api.request('/api/v1/empleados?raw=true').catch(() => []),
      ]);
      this.compras = compRes;
      this.proveedores = Array.isArray(provRes)
        ? provRes
        : provRes?.data || [];
      this.sedes = Array.isArray(sedeRes) ? sedeRes : sedeRes?.data || [];
      this.empleados = Array.isArray(empRes) ? empRes : empRes?.data || [];

      if (!this.addProdId && this.args.products?.[0]) {
        const firstP = this.args.products[0];
        this.addProdId = firstP.id_producto_db || firstP.id;
        this.addCost = (Number(firstP.precio || 20) * 0.5).toFixed(2);
      }

      if (this.selectedCompraId) {
        this._syncSelectedDrafts();
      }

      if (this.args.initialSupplierId) {
        this.openCreateModal(this.args.initialSupplierId);
        this.args.onClearInitialSupplier?.();
      }
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al cargar órdenes de compra.',
        false
      );
    } finally {
      this.isLoading = false;
    }
  };

  async _fetchComprasConDetalle() {
    try {
      const res = await this.api.request('/api/v1/inventario/compras');
      if (Array.isArray(res?.compras)) {
        return res.compras;
      }
    } catch {
      // Fallback directo con tablas relacionales si el endpoint enriquecido aún no desplegó
    }
    const [cabRes, detRes, provRes, sedeRes] = await Promise.all([
      this.api.request('/api/v1/compras?raw=true').catch(() => []),
      this.api.request('/api/v1/compra-detalle?raw=true').catch(() => []),
      this.api.request('/api/v1/proveedores?raw=true').catch(() => []),
      this.api.request('/api/v1/sedes?raw=true').catch(() => []),
    ]);
    const cabs = Array.isArray(cabRes) ? cabRes : cabRes?.data || [];
    const dets = Array.isArray(detRes) ? detRes : detRes?.data || [];
    const provs = Array.isArray(provRes) ? provRes : provRes?.data || [];
    const sedes = Array.isArray(sedeRes) ? sedeRes : sedeRes?.data || [];
    const prodMap = new Map(
      (this.args.products || []).map((p) => [p.id_producto_db, p.nombre])
    );
    const provMap = new Map(
      provs.map((p) => [p.id_proveedor, p.prv_razon_social])
    );
    const sedeMap = new Map(sedes.map((s) => [s.id_sede, s.sed_nombre]));

    return cabs
      .map((c) => {
        const lines = dets
          .filter((d) => d.id_compra === c.id_compra)
          .map((d) => ({
            ...d,
            producto_nombre: prodMap.get(d.id_producto) || d.id_producto,
          }));
        return {
          ...c,
          com_estado: String(c.com_estado || 'PENDIENTE').toUpperCase(),
          proveedor_nombre: provMap.get(c.id_proveedor) || c.id_proveedor,
          sede_nombre: sedeMap.get(c.id_sede) || c.id_sede,
          total_items: lines.length,
          detalles: lines,
        };
      })
      .sort((a, b) => String(b.id_compra).localeCompare(String(a.id_compra)));
  }

  _syncSelectedDrafts() {
    const comp = this.selectedCompra;
    if (!comp) return;
    this.headerEditProveedor = comp.id_proveedor || '';
    this.headerEditSede = comp.id_sede || '';
    const nextDrafts = {};
    for (const d of comp.detalles || []) {
      nextDrafts[d.id_producto] = {
        cantidad: String(d.cde_cantidad),
        costo_unit: String(d.cde_costo_unit),
      };
    }
    this.lineDrafts = nextDrafts;
    this._prepareReceptionLots(comp);
  }

  _prepareReceptionLots(comp) {
    const { fab, cad } = defaultDates();
    this.recepEmpleadoId = this.empleados[0]?.id_empleado || 'EMP0000001';
    this.recepObs = `Recepción orden ${comp.com_numero || comp.id_compra}`;
    this.recepLots = (comp.detalles || []).map((d, idx) => ({
      id_producto: d.id_producto,
      producto_nombre: d.producto_nombre,
      lot_numero: `LOT-${String(comp.id_compra).slice(-4)}-${idx + 1}`,
      fecha_fabricacion: fab,
      fecha_caducidad: cad,
      cantidad: String(d.cde_cantidad),
      costo_unit: String(d.cde_costo_unit),
    }));
  }

  setStatusFilter = (status) => {
    this.statusFilter = status;
  };

  updateSearch = (event) => {
    this.searchQuery = event.target.value;
  };

  updateField = (field, event) => {
    this[field] = event.target.value;
    if (field === 'addProdId') {
      const prod = (this.args.products || []).find(
        (p) => p.id_producto_db === event.target.value
      );
      if (prod) {
        this.addCost = (Number(prod.precio || 20) * 0.5).toFixed(2);
      }
    }
  };

  selectCompra = (compra) => {
    this.selectedCompraId = compra.id_compra;
    this.showRecepcionForm = false;
    this._syncSelectedDrafts();
  };

  closeDetail = () => {
    this.selectedCompraId = '';
    this.showRecepcionForm = false;
  };

  updateLineDraft = (idProducto, field, event) => {
    const prev = this.lineDrafts[idProducto] || {};
    this.lineDrafts = {
      ...this.lineDrafts,
      [idProducto]: {
        ...prev,
        [field]: event.target.value,
      },
    };
  };

  saveCompraHeader = async (event) => {
    event.preventDefault();
    if (!this.selectedCompra) return;
    this.busyId = this.selectedCompra.id_compra;
    try {
      await this.api.request(
        `/api/v1/inventario/compras/${encodeURIComponent(this.selectedCompra.id_compra)}`,
        {
          method: 'PUT',
          body: {
            id_proveedor: this.headerEditProveedor,
            id_sede: this.headerEditSede,
          },
        }
      );
      this.args.onNotify?.(
        `Cabecera de compra ${this.selectedCompra.com_numero} actualizada.`,
        true
      );
      await this.loadAll();
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al actualizar la cabecera de la compra.',
        false
      );
    } finally {
      this.busyId = '';
    }
  };

  saveCompraLine = async (idProducto) => {
    if (!this.selectedCompra) return;
    const draft = this.lineDrafts[idProducto] || {};
    const cantidad = Number.parseInt(String(draft.cantidad || '0'), 10);
    const costo_unit = Number(draft.costo_unit || 0);
    if (!Number.isInteger(cantidad) || cantidad <= 0) {
      this.args.onNotify?.('La cantidad debe ser un entero mayor que 0.', false);
      return;
    }
    if (!Number.isFinite(costo_unit) || costo_unit < 0) {
      this.args.onNotify?.('El costo unitario debe ser mayor o igual a 0.', false);
      return;
    }

    this.busyId = `line-${idProducto}`;
    try {
      await this.api.request(
        `/api/v1/inventario/compras/${encodeURIComponent(this.selectedCompra.id_compra)}/detalle/${encodeURIComponent(idProducto)}`,
        { method: 'PUT', body: { cantidad, costo_unit } }
      );
      this.args.onNotify?.(
        'Detalle de compra actualizado y total recalculado.',
        true
      );
      await this.loadAll();
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al guardar línea de compra.',
        false
      );
    } finally {
      this.busyId = '';
    }
  };

  removeCompraLine = (line) => {
    if (!this.selectedCompra) return;
    this.args.onConfirm?.({
      title: 'Quitar producto de la orden de compra',
      message: `¿Quitar "${line.producto_nombre}" de la orden ${this.selectedCompra.com_numero}?`,
      confirmLabel: 'Sí, quitar línea',
      danger: true,
      onAccept: async () => {
        try {
          await this.api.request(
            `/api/v1/inventario/compras/${encodeURIComponent(this.selectedCompra.id_compra)}/detalle/${encodeURIComponent(line.id_producto)}`,
            { method: 'DELETE' }
          );
          this.args.onNotify?.(
            'Línea eliminada y total de compra recalculado.',
            true
          );
          await this.loadAll();
        } catch (err) {
          this.args.onNotify?.(
            err?.message || 'No se pudo quitar la línea de compra.',
            false
          );
        }
      },
    });
  };

  addCompraLine = async (event) => {
    event.preventDefault();
    if (!this.selectedCompra || !this.addProdId) return;
    const cantidad = Number.parseInt(String(this.addQty || '1'), 10);
    const costo_unit = Number(this.addCost || 0);
    if (!Number.isInteger(cantidad) || cantidad <= 0) {
      this.args.onNotify?.('Ingresa una cantidad válida > 0.', false);
      return;
    }

    this.busyId = 'add-line';
    try {
      await this.api.request(
        `/api/v1/inventario/compras/${encodeURIComponent(this.selectedCompra.id_compra)}/detalle`,
        {
          method: 'POST',
          body: {
            id_producto: this.addProdId,
            cantidad,
            costo_unit,
          },
        }
      );
      this.args.onNotify?.(
        'Producto agregado al detalle de la orden de compra.',
        true
      );
      await this.loadAll();
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al agregar producto a la compra.',
        false
      );
    } finally {
      this.busyId = '';
    }
  };

  toggleRecepcion = () => {
    this.showRecepcionForm = !this.showRecepcionForm;
    if (this.showRecepcionForm && this.selectedCompra) {
      this._prepareReceptionLots(this.selectedCompra);
    }
  };

  updateRecepLotField = (idx, field, event) => {
    if (this.recepLots[idx]) {
      this.recepLots[idx][field] = event.target.value;
    }
  };

  submitRecepcion = async (event) => {
    event.preventDefault();
    if (!this.selectedCompra) return;
    this.busyId = `rec-${this.selectedCompra.id_compra}`;
    try {
      await this.api.request(
        `/api/v1/inventario/compras/${encodeURIComponent(this.selectedCompra.id_compra)}/recepcion`,
        {
          method: 'POST',
          body: {
            id_empleado:
              this.recepEmpleadoId ||
              this.empleados[0]?.id_empleado ||
              'EMP0000001',
            observacion: this.recepObs,
            lotes: this.recepLots.map((l) => ({
              id_producto: l.id_producto,
              lot_numero: l.lot_numero,
              fecha_fabricacion: l.fecha_fabricacion,
              fecha_caducidad: l.fecha_caducidad,
              cantidad: Number.parseInt(String(l.cantidad || '0'), 10),
              costo_unit: Number(l.costo_unit || 0),
            })),
          },
        }
      );
      this.showRecepcionForm = false;
      this.args.onNotify?.(
        `Compra ${this.selectedCompra.com_numero} recibida en bodega. Nuevos lotes FEFO publicados en catálogo.`,
        true
      );
      await Promise.all([this.loadAll(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al confirmar la recepción de lotes FEFO.',
        false
      );
    } finally {
      this.busyId = '';
    }
  };

  requestAnularCompra = (compra) => {
    this.args.onConfirm?.({
      title: 'Anular orden de compra',
      message: `¿Anular la orden de compra ${compra.com_numero}? No podrá recibirse en bodega después de anulada.`,
      confirmLabel: 'Sí, anular compra',
      danger: true,
      onAccept: async () => {
        this.busyId = compra.id_compra;
        try {
          await this.api.request(
            `/api/v1/inventario/compras/${encodeURIComponent(compra.id_compra)}/anular`,
            { method: 'POST', body: {} }
          );
          this.args.onNotify?.(
            `Orden de compra ${compra.com_numero} anulada correctamente.`,
            true
          );
          await this.loadAll();
        } catch (err) {
          this.args.onNotify?.(
            err?.message || 'No se pudo anular la compra.',
            false
          );
        } finally {
          this.busyId = '';
        }
      },
    });
  };

  // --- Modal Nueva Orden de Compra ---
  openCreateModal = (preselectedProvId = null) => {
    const firstProd = this.args.products?.[0];
    const prodId = firstProd?.id_producto_db || '';
    const estCost = firstProd
      ? (Number(firstProd.precio || 20) * 0.5).toFixed(2)
      : '10.00';

    this.newProveedorId =
      preselectedProvId || this.proveedores[0]?.id_proveedor || '';
    this.newSedeId = this.sedes[0]?.id_sede || 'SED0000001';
    this.newLines = prodId
      ? [{ uid: 1, id_producto: prodId, cantidad: '10', costo_unit: estCost }]
      : [];
    this.createError = '';
    this.createModalOpen = true;
  };

  closeCreateModal = () => {
    if (this.isSavingCreate) return;
    this.createModalOpen = false;
  };

  addNewOrderLine = () => {
    const firstProd = this.args.products?.[0];
    const prodId = firstProd?.id_producto_db || '';
    const estCost = firstProd
      ? (Number(firstProd.precio || 20) * 0.5).toFixed(2)
      : '10.00';
    this.newLines = [
      ...this.newLines,
      {
        uid: Date.now() + Math.random(),
        id_producto: prodId,
        cantidad: '5',
        costo_unit: estCost,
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
      this.newLines = this.newLines.map((l) => {
        if (l.uid !== uid) return l;
        const prod = (this.args.products || []).find(
          (p) => p.id_producto_db === val
        );
        return {
          ...l,
          id_producto: val,
          costo_unit: prod
            ? (Number(prod.precio || 20) * 0.5).toFixed(2)
            : l.costo_unit,
        };
      });
      return;
    }
    const line = this.newLines.find((l) => l.uid === uid);
    if (line) {
      line[field] = val;
      this.linesTick += 1;
    }
  };

  submitCreatePurchase = async (event) => {
    event.preventDefault();
    this.createError = '';
    if (!this.newProveedorId) {
      this.createError = 'Selecciona un proveedor válido (o créalo primero en Proveedores).';
      return;
    }
    if (!this.newSedeId) {
      this.createError = 'Selecciona la sede de recepción.';
      return;
    }
    if (this.newLines.length === 0) {
      this.createError = 'Agrega al menos un producto al detalle.';
      return;
    }

    const items = [];
    for (const l of this.newLines) {
      const cantidad = Number.parseInt(String(l.cantidad || '0'), 10);
      const costo_unit = Number(l.costo_unit || 0);
      if (!l.id_producto || !Number.isInteger(cantidad) || cantidad <= 0) {
        this.createError = 'Cada línea debe tener un producto y cantidad > 0.';
        return;
      }
      items.push({ id_producto: l.id_producto, cantidad, costo_unit });
    }

    this.isSavingCreate = true;
    try {
      const res = await this.api.request('/api/v1/inventario/compras', {
        method: 'POST',
        body: {
          id_proveedor: this.newProveedorId,
          id_sede: this.newSedeId,
          items,
        },
      });
      const createdId = res?.compra?.id_compra || '';
      const createdNum = res?.compra?.com_numero || createdId;
      this.createModalOpen = false;
      this.args.onNotify?.(
        `Orden de compra ${createdNum} creada en estado PENDIENTE. Revisa su detalle y confírmala cuando ingrese a bodega.`,
        true
      );
      if (createdId) this.selectedCompraId = createdId;
      await this.loadAll();
    } catch (err) {
      this.createError =
        err?.message || 'No se pudo registrar la orden de compra.';
    } finally {
      this.isSavingCreate = false;
    }
  };

  <template>
    <section aria-label="Compras Cabecera y Detalle">
      <div class="admin-toolbar">
        <div class="admin-toolbar-left">
          <h2 class="titulo-seccion-form u-m-0">
            Órdenes de Compra (Cabecera → Detalle → Recepción FEFO)
          </h2>
          <p class="u-s-483e42 u-m-0">
            Paso 2: primero visualiza las cabeceras de compra; selecciona una para editar sus productos o recibir lotes en inventario.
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
            id="btn-nueva-compra-admin"
            class="boton-primario"
            {{on "click" (fn this.openCreateModal null)}}
          >
            + Nueva Orden de Compra
          </button>
        </div>
      </div>

      <div class="admin-resumen-grid">
        <div class="admin-resumen-card">
          <span class="admin-resumen-label">Total Órdenes</span>
          <span class="admin-resumen-value">{{this.totalCompras}}</span>
        </div>
        <div class="admin-resumen-card por-vencer">
          <span class="admin-resumen-label">Pendientes de Recibir</span>
          <span class="admin-resumen-value">{{this.pendientesCount}}</span>
        </div>
        <div class="admin-resumen-card vigente">
          <span class="admin-resumen-label">Recibidas en Bodega</span>
          <span class="admin-resumen-value">{{this.recibidasCount}}</span>
        </div>
        <div class="admin-resumen-card">
          <span class="admin-resumen-label">Inversión Activa</span>
          <span class="admin-resumen-value">{{formatMoney this.inversionTotal}}</span>
        </div>
      </div>

      <div class="admin-filter-row dual">
        <div class="admin-pills-group" role="group" aria-label="Filtrar compras por estado">
          {{#each (array "TODOS" "PENDIENTE" "RECIBIDA" "ANULADA") as |st|}}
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
          <label for="filtro-compras-q" class="sr-only">Buscar compras</label>
          <input
            id="filtro-compras-q"
            type="text"
            class="campo-control"
            placeholder="Buscar por número COM, proveedor, RUC o sede..."
            value={{this.searchQuery}}
            {{on "input" this.updateSearch}}
          />
        </div>
      </div>

      <div class="tabla-admin-wrap u-mb-20">
        <table class="tabla-admin">
          <thead>
            <tr>
              <th>Cabecera / Nº</th>
              <th>Proveedor</th>
              <th>Sede</th>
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
                <td colspan="8" class="u-text-center u-col-muted">Cargando cabeceras de compras...</td>
              </tr>
            {{else if this.filteredCompras.length}}
              {{#each this.filteredCompras as |c|}}
                <tr class={{if (isEq this.selectedCompraId c.id_compra) "fila-seleccionada"}}>
                  <td>
                    <strong>{{if c.com_numero c.com_numero c.id_compra}}</strong>
                    <div class="u-s-483e42"><code>{{c.id_compra}}</code></div>
                  </td>
                  <td>{{c.proveedor_nombre}}</td>
                  <td>{{c.sede_nombre}}</td>
                  <td>{{fmtDate c.com_fecha}}</td>
                  <td>{{c.total_items}}</td>
                  <td><strong>{{formatMoney c.com_total}}</strong></td>
                  <td>
                    <span class="badge-estado {{compraBadgeClass c.com_estado}}">
                      {{c.com_estado}}
                    </span>
                  </td>
                  <td>
                    <div class="u-flex-gap-6">
                      <button
                        type="button"
                        class="btn-accion-sm btn-accion-primario"
                        {{on "click" (fn this.selectCompra c)}}
                      >
                        📋 Ver / Editar Detalle
                      </button>
                      {{#if (isEq c.com_estado "PENDIENTE")}}
                        <button
                          type="button"
                          class="btn-accion-sm peligro"
                          disabled={{isEq this.busyId c.id_compra}}
                          {{on "click" (fn this.requestAnularCompra c)}}
                        >
                          Anular
                        </button>
                      {{/if}}
                    </div>
                  </td>
                </tr>
              {{/each}}
            {{else}}
              <tr>
                <td colspan="8" class="u-text-center u-col-muted">
                  No hay órdenes de compra para este filtro.
                </td>
              </tr>
            {{/if}}
          </tbody>
        </table>
      </div>

      {{#if this.selectedCompra}}
        <div class="detail-drawer-card" id="panel-detalle-compra">
          <div class="admin-toolbar">
            <div>
              <span class="u-s-a37bd3">DETALLE DE CABECERA SELECCIONADA</span>
              <h3 class="u-m-0">
                Orden {{this.selectedCompra.com_numero}} ({{this.selectedCompra.id_compra}})
                <span class="badge-estado {{compraBadgeClass this.selectedCompra.com_estado}}">
                  {{this.selectedCompra.com_estado}}
                </span>
              </h3>
              <p class="u-s-483e42 u-m-0">
                Proveedor: <strong>{{this.selectedCompra.proveedor_nombre}}</strong> · Sede: <strong>{{this.selectedCompra.sede_nombre}}</strong> · Total: <strong>{{formatMoney this.selectedCompra.com_total}}</strong>
                {{#if this.selectedCompra.oen_numero}}
                  · Ingreso bodega: <code>{{this.selectedCompra.oen_numero}}</code>
                {{/if}}
              </p>
            </div>
            <div class="admin-toolbar-actions">
              {{#if this.isSelectedPendiente}}
                <button
                  type="button"
                  class="boton-primario"
                  {{on "click" this.toggleRecepcion}}
                >
                  {{if this.showRecepcionForm "Ocultar Recepción FEFO" "📥 Recibir Stock en Bodega"}}
                </button>
              {{/if}}
              <button type="button" class="boton-secundario" {{on "click" this.closeDetail}}>
                Cerrar detalle
              </button>
            </div>
          </div>

          {{#if this.isSelectedPendiente}}
            <form class="detail-subbox" {{on "submit" this.saveCompraHeader}}>
              <h4 class="u-m-0-0-10">Editar Cabecera (Permitido mientras está PENDIENTE)</h4>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="ed-comp-prov">Proveedor</label>
                  <select
                    id="ed-comp-prov"
                    class="campo-control"
                    value={{this.headerEditProveedor}}
                    {{on "change" (fn this.updateField "headerEditProveedor")}}
                  >
                    {{#each this.proveedores as |pr|}}
                      <option value={{pr.id_proveedor}} selected={{isEq pr.id_proveedor this.headerEditProveedor}}>{{pr.prv_razon_social}}</option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="ed-comp-sede">Sede destino</label>
                  <select
                    id="ed-comp-sede"
                    class="campo-control"
                    value={{this.headerEditSede}}
                    {{on "change" (fn this.updateField "headerEditSede")}}
                  >
                    {{#each this.sedes as |s|}}
                      <option value={{s.id_sede}} selected={{isEq s.id_sede this.headerEditSede}}>{{s.sed_nombre}}</option>
                    {{/each}}
                  </select>
                </div>
              </div>
              <button
                type="submit"
                class="boton-secundario"
                disabled={{isEq this.busyId this.selectedCompra.id_compra}}
              >
                Guardar Cambios de Cabecera
              </button>
            </form>
          {{/if}}

          <h4 class="u-mt-16 u-mb-8">Líneas de Detalle (CompraDetalle)</h4>
          <div class="tabla-admin-wrap u-mb-14">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Producto</th>
                  <th>Cantidad</th>
                  <th>Costo Unit. ($)</th>
                  <th>Subtotal</th>
                  {{#if this.isSelectedPendiente}}
                    <th>Acciones de Línea</th>
                  {{/if}}
                </tr>
              </thead>
              <tbody>
                {{#each this.selectedCompra.detalles key="id_producto" as |line|}}
                  <tr>
                    <td>
                      <strong>{{line.producto_nombre}}</strong>
                      <div class="u-s-483e42"><code>{{line.id_producto}}</code></div>
                    </td>
                    <td>
                      {{#if this.isSelectedPendiente}}
                        <label for="cqty-{{line.id_producto}}" class="sr-only">Cantidad</label>
                        <input
                          id="cqty-{{line.id_producto}}"
                          type="number"
                          min="1"
                          class="campo-control input-compact"
                          value={{draftVal this.lineDrafts line.id_producto "cantidad" line.cde_cantidad}}
                          {{on "input" (fn this.updateLineDraft line.id_producto "cantidad")}}
                        />
                      {{else}}
                        {{line.cde_cantidad}}
                      {{/if}}
                    </td>
                    <td>
                      {{#if this.isSelectedPendiente}}
                        <label for="ccost-{{line.id_producto}}" class="sr-only">Costo unitario</label>
                        <input
                          id="ccost-{{line.id_producto}}"
                          type="number"
                          step="0.01"
                          min="0"
                          class="campo-control input-compact"
                          value={{draftVal this.lineDrafts line.id_producto "costo_unit" line.cde_costo_unit}}
                          {{on "input" (fn this.updateLineDraft line.id_producto "costo_unit")}}
                        />
                      {{else}}
                        {{formatMoney line.cde_costo_unit}}
                      {{/if}}
                    </td>
                    <td><strong>{{formatMoney line.cde_subtotal}}</strong></td>
                    {{#if this.isSelectedPendiente}}
                      <td>
                        <div class="u-flex-gap-6">
                          <button
                            type="button"
                            class="btn-accion-sm btn-accion-primario"
                            {{on "click" (fn this.saveCompraLine line.id_producto)}}
                          >
                            Guardar línea
                          </button>
                          <button
                            type="button"
                            class="btn-accion-sm peligro"
                            {{on "click" (fn this.removeCompraLine line)}}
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

          {{#if this.isSelectedPendiente}}
            <form class="detail-subbox" {{on "submit" this.addCompraLine}}>
              <h4 class="u-m-0-0-10">+ Agregar Producto al Detalle de esta Compra</h4>
              <div class="fila-formulario tres">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="add-comp-prod">Producto</label>
                  <select
                    id="add-comp-prod"
                    class="campo-control"
                    value={{this.addProdId}}
                    {{on "change" (fn this.updateField "addProdId")}}
                  >
                    {{#each @products as |p|}}
                      <option value={{p.id_producto_db}} selected={{isEq p.id_producto_db this.addProdId}}>
                        {{p.nombre}} ({{p.id_producto_db}})
                      </option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="add-comp-qty">Cantidad</label>
                  <input
                    id="add-comp-qty"
                    type="number"
                    min="1"
                    class="campo-control"
                    value={{this.addQty}}
                    {{on "input" (fn this.updateField "addQty")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="add-comp-cost">Costo Unitario ($)</label>
                  <input
                    id="add-comp-cost"
                    type="number"
                    step="0.01"
                    min="0"
                    class="campo-control"
                    value={{this.addCost}}
                    {{on "input" (fn this.updateField "addCost")}}
                  />
                </div>
              </div>
              <button
                type="submit"
                class="boton-primario"
                disabled={{isEq this.busyId "add-line"}}
              >
                {{if (isEq this.busyId "add-line") "Agregando..." "+ Agregar Línea al Detalle"}}
              </button>
            </form>
          {{/if}}

          {{#if this.showRecepcionForm}}
            <form class="detail-subbox recepcion-highlight u-mt-14" {{on "submit" this.submitRecepcion}}>
              <h4 class="u-m-0-0-10">Recepción a Bodega · Crear Lotes FEFO y Publicar Stock</h4>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="rec-emp">Empleado responsable *</label>
                  <select
                    id="rec-emp"
                    class="campo-control"
                    value={{this.recepEmpleadoId}}
                    {{on "change" (fn this.updateField "recepEmpleadoId")}}
                  >
                    {{#each this.empleados as |emp|}}
                      <option value={{emp.id_empleado}} selected={{isEq emp.id_empleado this.recepEmpleadoId}}>
                        {{emp.emp_nombres}} {{emp.emp_apellidos}} ({{emp.id_empleado}})
                      </option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="rec-obs">Observación</label>
                  <input
                    id="rec-obs"
                    type="text"
                    class="campo-control"
                    value={{this.recepObs}}
                    {{on "input" (fn this.updateField "recepObs")}}
                  />
                </div>
              </div>

              <div class="tabla-admin-wrap u-mb-12">
                <table class="tabla-admin">
                  <thead>
                    <tr>
                      <th>Producto</th>
                      <th>Nº Lote</th>
                      <th>F. Fabricación</th>
                      <th>F. Caducidad</th>
                      <th>Cant.</th>
                      <th>Costo ($)</th>
                    </tr>
                  </thead>
                  <tbody>
                    {{#each this.recepLots key="id_producto" as |lot idx|}}
                      <tr>
                        <td><strong>{{lot.producto_nombre}}</strong></td>
                        <td>
                          <label for="rlot-{{idx}}" class="sr-only">Número lote</label>
                          <input
                            id="rlot-{{idx}}"
                            type="text"
                            class="campo-control input-compact"
                            value={{lot.lot_numero}}
                            {{on "input" (fn this.updateRecepLotField idx "lot_numero")}}
                          />
                        </td>
                        <td>
                          <label for="rfab-{{idx}}" class="sr-only">Fabricación</label>
                          <input
                            id="rfab-{{idx}}"
                            type="date"
                            class="campo-control"
                            value={{lot.fecha_fabricacion}}
                            {{on "input" (fn this.updateRecepLotField idx "fecha_fabricacion")}}
                          />
                        </td>
                        <td>
                          <label for="rcad-{{idx}}" class="sr-only">Caducidad</label>
                          <input
                            id="rcad-{{idx}}"
                            type="date"
                            class="campo-control"
                            value={{lot.fecha_caducidad}}
                            {{on "input" (fn this.updateRecepLotField idx "fecha_caducidad")}}
                          />
                        </td>
                        <td>
                          <label for="rqty-{{idx}}" class="sr-only">Cantidad</label>
                          <input
                            id="rqty-{{idx}}"
                            type="number"
                            min="1"
                            class="campo-control input-compact"
                            value={{lot.cantidad}}
                            {{on "input" (fn this.updateRecepLotField idx "cantidad")}}
                          />
                        </td>
                        <td>
                          <label for="rcost-{{idx}}" class="sr-only">Costo</label>
                          <input
                            id="rcost-{{idx}}"
                            type="number"
                            step="0.01"
                            min="0"
                            class="campo-control input-compact"
                            value={{lot.costo_unit}}
                            {{on "input" (fn this.updateRecepLotField idx "costo_unit")}}
                          />
                        </td>
                      </tr>
                    {{/each}}
                  </tbody>
                </table>
              </div>

              <button type="submit" class="boton-primario">
                ✓ Confirmar Recepción FEFO y Sumar al Catálogo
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
            aria-labelledby="titulo-modal-nueva-compra"
          >
            <div class="admin-modal-header">
              <h3 id="titulo-modal-nueva-compra" class="u-m-0">
                Registrar Nueva Orden de Compra (Cabecera + Detalles)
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

            <form {{on "submit" this.submitCreatePurchase}}>
              <div class="fila-formulario">
                <div class="campo-grupo">
                  <div class="campo-label-row">
                    <label class="campo-etiqueta" for="new-comp-prov">Proveedor *</label>
                    {{#if @onGoSuppliers}}
                      <button
                        type="button"
                        class="btn-link-inline"
                        {{on "click" @onGoSuppliers}}
                      >
                        + Ir a Proveedores
                      </button>
                    {{/if}}
                  </div>
                  <select
                    id="new-comp-prov"
                    class="campo-control"
                    value={{this.newProveedorId}}
                    {{on "change" (fn this.updateField "newProveedorId")}}
                  >
                    {{#each this.proveedores as |pr|}}
                      <option value={{pr.id_proveedor}} selected={{isEq pr.id_proveedor this.newProveedorId}}>
                        {{pr.prv_razon_social}} ({{pr.prv_ruc}})
                      </option>
                    {{/each}}
                  </select>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="new-comp-sede">Sede receptora *</label>
                  <select
                    id="new-comp-sede"
                    class="campo-control"
                    value={{this.newSedeId}}
                    {{on "change" (fn this.updateField "newSedeId")}}
                  >
                    {{#each this.sedes as |s|}}
                      <option value={{s.id_sede}} selected={{isEq s.id_sede this.newSedeId}}>{{s.sed_nombre}}</option>
                    {{/each}}
                  </select>
                </div>
              </div>

              <div class="campo-label-row u-mb-8">
                <strong>Productos incluidos en la compra</strong>
                <button
                  type="button"
                  class="btn-accion-sm btn-accion-primario"
                  {{on "click" this.addNewOrderLine}}
                >
                  + Agregar otro producto
                </button>
              </div>

              {{#each this.newLines key="uid" as |line idx|}}
                <div class="linea-dinamica-row">
                  <div>
                    <label for="ncomp-p-{{idx}}" class="sr-only">Producto</label>
                    <select
                      id="ncomp-p-{{idx}}"
                      class="campo-control"
                      value={{line.id_producto}}
                      {{on "change" (fn this.updateNewOrderLine line.uid "id_producto")}}
                    >
                      {{#each @products as |p|}}
                        <option value={{p.id_producto_db}} selected={{isEq p.id_producto_db line.id_producto}}>
                          {{p.nombre}} ({{p.id_producto_db}})
                        </option>
                      {{/each}}
                    </select>
                  </div>
                  <div>
                    <label for="ncomp-q-{{idx}}" class="sr-only">Cantidad</label>
                    <input
                      id="ncomp-q-{{idx}}"
                      type="number"
                      min="1"
                      class="campo-control"
                      placeholder="Cant."
                      value={{line.cantidad}}
                      {{on "input" (fn this.updateNewOrderLine line.uid "cantidad")}}
                    />
                  </div>
                  <div>
                    <label for="ncomp-c-{{idx}}" class="sr-only">Costo</label>
                    <input
                      id="ncomp-c-{{idx}}"
                      type="number"
                      step="0.01"
                      min="0"
                      class="campo-control"
                      placeholder="Costo"
                      value={{line.costo_unit}}
                      {{on "input" (fn this.updateNewOrderLine line.uid "costo_unit")}}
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
                Total Orden de Compra: <strong>{{formatMoney this.newOrderTotal}}</strong>
              </div>

              <div class="admin-modal-footer">
                <button
                  type="button"
                  class="boton-secundario"
                  disabled={{this.isSavingCreate}}
                  {{on "click" this.closeCreateModal}}
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  class="boton-primario"
                  disabled={{this.isSavingCreate}}
                >
                  {{if this.isSavingCreate "Registrando Orden..." "Guardar Orden de Compra (PENDIENTE)"}}
                </button>
              </div>
            </form>
          </div>
        </div>
      {{/if}}
    </section>
  </template>
}
