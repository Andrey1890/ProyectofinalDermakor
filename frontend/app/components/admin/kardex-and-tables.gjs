import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';

function isEq(a, b) {
  return String(a ?? '') === String(b ?? '');
}

function getProp(obj, key) {
  if (!obj || !key) return '';
  const val = obj[key];
  if (val === null || val === undefined) return '—';
  if (typeof val === 'object') return JSON.stringify(val);
  return String(val);
}

function semaforoClass(semaforo) {
  const s = String(semaforo || '').toUpperCase();
  if (s === 'VENCIDO') return 'vencido';
  if (s === 'POR_VENCER') return 'por-vencer';
  return 'vigente';
}

const MASTER_DETAIL_MAP = {
  compras: { childSlug: 'compra-detalle', fk: 'id_compra', label: 'Ver Detalle Compra' },
  pedidos: { childSlug: 'pedido-detalle', fk: 'id_pedido', label: 'Ver Detalle Pedido' },
  'ordenes-entrada': { childSlug: 'orden-entrada-detalle', fk: 'id_orden_entrada', label: 'Ver Lotes Entrada' },
  'ordenes-salida': { childSlug: 'orden-salida-detalle', fk: 'id_orden_salida', label: 'Ver Lotes Salida' },
  'ajustes-inventario': { childSlug: 'ajuste-detalle', fk: 'id_ajuste', label: 'Ver Detalle Ajuste' },
  carritos: { childSlug: 'carrito-detalle', fk: 'id_carrito', label: 'Ver Items Carrito' },
};

export default class KardexAndTables extends Component {
  @service api;
  @service catalog;

  @tracked sedes = [];
  @tracked empleados = [];
  @tracked kardexProdId = '';
  @tracked kardexMovimientos = [];
  @tracked kardexResumen = null;
  @tracked lotesList = [];

  @tracked ajusteLoteId = '';
  @tracked ajusteTipo = 'INGRESO';
  @tracked ajusteCantidad = '5';
  @tracked ajusteMotivo = 'Reabastecimiento manual';
  @tracked isSavingAjuste = false;

  @tracked entitiesMeta = [];
  @tracked selectedEntitySlug = 'productos';
  @tracked entityRows = [];
  @tracked entityCols = [];
  @tracked entitySearch = '';
  @tracked parentFilterCol = '';
  @tracked parentFilterVal = '';
  @tracked isLoadingEntity = false;

  constructor() {
    super(...arguments);
    if (this.args.mode === 'tablas') {
      this.loadEntitiesTab();
    } else {
      this.loadKardexSection();
    }
  }

  get masterDetailCfg() {
    return MASTER_DETAIL_MAP[this.selectedEntitySlug] || null;
  }

  get filteredEntityRows() {
    let rows = this.entityRows;
    if (this.parentFilterCol && this.parentFilterVal) {
      rows = rows.filter(
        (r) => String(r[this.parentFilterCol] || '').trim() === this.parentFilterVal
      );
    }
    const q = this.entitySearch.trim().toLowerCase();
    if (!q) return rows.slice(0, 60);
    return rows
      .filter((row) =>
        Object.values(row || {}).some((v) =>
          String(v ?? '').toLowerCase().includes(q)
        )
      )
      .slice(0, 60);
  }

  updateField = (field, event) => {
    this[field] = event.target.value;
  };

  loadKardexSection = async () => {
    try {
      const firstId = this.args.products?.[0]?.id_producto_db || '';
      if (!this.kardexProdId && firstId) {
        this.kardexProdId = firstId;
      }
      const [sedesRes, empRes] = await Promise.all([
        this.api.request('/api/v1/sedes?raw=true').catch(() => []),
        this.api.request('/api/v1/empleados?raw=true').catch(() => []),
      ]);
      this.sedes = Array.isArray(sedesRes) ? sedesRes : sedesRes?.data || [];
      this.empleados = Array.isArray(empRes) ? empRes : empRes?.data || [];
      await this.queryKardex();
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al cargar Kárdex.',
        false
      );
    }
  };

  queryKardex = async () => {
    const prodId =
      this.kardexProdId || this.args.products?.[0]?.id_producto_db || '';
    if (!prodId) return;
    this.kardexProdId = prodId;
    try {
      const [kData, lData] = await Promise.all([
        this.api.request(
          `/api/v1/inventario/kardex?id_producto=${encodeURIComponent(prodId)}`
        ),
        this.api.request(
          `/api/v1/inventario/lotes?id_producto=${encodeURIComponent(prodId)}`
        ),
      ]);
      this.kardexResumen = kData || null;
      this.kardexMovimientos = kData?.movimientos || [];
      this.lotesList = lData?.lotes || [];
      if (this.lotesList[0]) {
        this.ajusteLoteId = this.lotesList[0].id_lote;
      }
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al consultar Kárdex y lotes.',
        false
      );
    }
  };

  onSelectKardexProd = async (event) => {
    this.kardexProdId = event.target.value;
    await this.queryKardex();
  };

  submitAjuste = async (event) => {
    event.preventDefault();
    if (!this.ajusteLoteId) {
      this.args.onNotify?.(
        'Este producto no tiene un lote activo seleccionado para ajustar.',
        false
      );
      return;
    }
    this.isSavingAjuste = true;
    try {
      const res = await this.api.request('/api/v1/inventario/ajustes', {
        method: 'POST',
        body: {
          id_sede: this.sedes[0]?.id_sede || 'SED0000001',
          id_empleado: this.empleados[0]?.id_empleado || 'EMP0000001',
          tipo: this.ajusteTipo,
          motivo: this.ajusteMotivo,
          observacion: 'Ajuste ejecutado desde Panel Admin Ember',
          items: [
            {
              id_lote: this.ajusteLoteId,
              cantidad: Number.parseInt(this.ajusteCantidad || '1', 10),
            },
          ],
        },
      });
      this.args.onNotify?.(
        `Ajuste ${res?.ajuste?.aju_numero || ''} registrado y stock FEFO actualizado.`,
        true
      );
      await Promise.all([this.queryKardex(), this.args.onRefreshCatalog?.()]);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al registrar ajuste.',
        false
      );
    } finally {
      this.isSavingAjuste = false;
    }
  };

  loadEntitiesTab = async () => {
    this.isLoadingEntity = true;
    try {
      if (this.entitiesMeta.length === 0) {
        const meta = await this.api.request('/api/v1/meta/entidades');
        this.entitiesMeta = meta?.entidades || [];
      }
      await this.loadEntityRows(this.selectedEntitySlug);
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'No se pudieron cargar las tablas.',
        false
      );
    } finally {
      this.isLoadingEntity = false;
    }
  };

  onSelectEntity = async (event) => {
    this.selectedEntitySlug = event.target.value;
    this.parentFilterCol = '';
    this.parentFilterVal = '';
    await this.loadEntityRows(this.selectedEntitySlug);
  };

  jumpToChildDetail = async (row) => {
    const cfg = this.masterDetailCfg;
    if (!cfg) return;
    const pkVal = String(row[cfg.fk] || '').trim();
    this.selectedEntitySlug = cfg.childSlug;
    this.parentFilterCol = cfg.fk;
    this.parentFilterVal = pkVal;
    await this.loadEntityRows(cfg.childSlug);
  };

  clearParentFilter = () => {
    this.parentFilterCol = '';
    this.parentFilterVal = '';
  };

  loadEntityRows = async (slug) => {
    this.isLoadingEntity = true;
    try {
      const res =
        slug === 'productos'
          ? await this.catalog.loadProducts(true)
          : await this.api.request(`/api/v1/${encodeURIComponent(slug)}?raw=true`);
      const rows = Array.isArray(res) ? res : res?.data || [];
      this.entityRows = rows;
      this.entityCols =
        rows.length > 0 ? Object.keys(rows[0]).slice(0, 7) : [];
    } catch (err) {
      this.args.onNotify?.(err?.message || 'Error cargando tabla.', false);
    } finally {
      this.isLoadingEntity = false;
    }
  };

  <template>
    {{#if (isEq @mode "tablas")}}
      <section aria-label="Explorador relacional de 30 tablas">
        <div class="caja-formulario u-s-7002f9">
          <div class="admin-toolbar u-mb-12">
            <div>
              <h2 class="titulo-seccion-form u-m-0">Explorador Relacional (30 Tablas Prisma + Supabase)</h2>
              <p class="u-s-483e42 u-m-0">
                Navegación Cabecera → Detalle: las tablas maestras (Compras, Pedidos, Entradas, Salidas, Ajustes) permiten abrir sus líneas hijas filtradas.
              </p>
            </div>
            <button
              type="button"
              class="boton-secundario"
              disabled={{this.isLoadingEntity}}
              {{on "click" this.loadEntitiesTab}}
            >
              {{if this.isLoadingEntity "Cargando..." "↻ Recargar tabla"}}
            </button>
          </div>

          <div class="fila-formulario">
            <div class="campo-grupo">
              <label class="campo-etiqueta" for="emb-ent-select">Tabla / Entidad relacional</label>
              <select
                id="emb-ent-select"
                class="campo-control"
                value={{this.selectedEntitySlug}}
                {{on "change" this.onSelectEntity}}
              >
                {{#each this.entitiesMeta as |ent|}}
                  <option value={{ent.slug}} selected={{isEq ent.slug this.selectedEntitySlug}}>{{ent.titulo}} ({{ent.slug}})</option>
                {{/each}}
              </select>
            </div>
            <div class="campo-grupo">
              <label class="campo-etiqueta" for="emb-ent-search">Buscar dentro de la tabla</label>
              <input
                id="emb-ent-search"
                type="text"
                class="campo-control"
                placeholder="Filtrar registros por ID, nombre, estado o fecha..."
                value={{this.entitySearch}}
                {{on "input" (fn this.updateField "entitySearch")}}
              />
            </div>
          </div>

          {{#if this.parentFilterVal}}
            <div class="admin-info-banner">
              <span>
                Mostrando detalle filtrado para <code>{{this.parentFilterCol}} = {{this.parentFilterVal}}</code>
              </span>
              <button
                type="button"
                class="btn-accion-sm"
                {{on "click" this.clearParentFilter}}
              >
                Ver todos los registros
              </button>
            </div>
          {{/if}}
        </div>

        <div class="tabla-admin-wrap">
          <table class="tabla-admin">
            <thead>
              <tr>
                {{#if this.masterDetailCfg}}
                  <th>Navegación Detalle</th>
                {{/if}}
                {{#each this.entityCols as |col|}}
                  <th>{{col}}</th>
                {{/each}}
              </tr>
            </thead>
            <tbody>
              {{#each this.filteredEntityRows as |row|}}
                <tr>
                  {{#if this.masterDetailCfg}}
                    <td>
                      <button
                        type="button"
                        class="btn-accion-sm btn-accion-primario"
                        {{on "click" (fn this.jumpToChildDetail row)}}
                      >
                        {{this.masterDetailCfg.label}} →
                      </button>
                    </td>
                  {{/if}}
                  {{#each this.entityCols as |col|}}
                    <td>{{getProp row col}}</td>
                  {{/each}}
                </tr>
              {{/each}}
            </tbody>
          </table>
        </div>
      </section>
    {{else}}
      <section aria-label="Kárdex y Lotes FEFO">
        <div class="caja-formulario u-s-7002f9">
          <h2 class="titulo-seccion-form">Kárdex, Lotes FEFO y Ajustes Directos</h2>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="emb-kardex-prod">Seleccionar producto</label>
            <select
              id="emb-kardex-prod"
              class="campo-control"
              value={{this.kardexProdId}}
              {{on "change" this.onSelectKardexProd}}
            >
              {{#each @products as |p|}}
                <option value={{p.id_producto_db}} selected={{isEq p.id_producto_db this.kardexProdId}}>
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
                  <option value="INGRESO" selected={{isEq "INGRESO" this.ajusteTipo}}>INGRESO (+)</option>
                  <option value="EGRESO" selected={{isEq "EGRESO" this.ajusteTipo}}>EGRESO (-)</option>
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
            <button type="submit" class="boton-primario" disabled={{this.isSavingAjuste}}>
              {{if this.isSavingAjuste "Aplicando ajuste..." "Aplicar Ajuste"}}
            </button>
          </form>
        </div>

        <div class="tabla-admin-wrap u-s-7002f9">
          <table class="tabla-admin">
            <thead>
              <tr>
                <th>Lote</th>
                <th>Caducidad</th>
                <th>Semáforo</th>
                <th>Stock</th>
                <th>Estado</th>
              </tr>
            </thead>
            <tbody>
              {{#each this.lotesList as |l|}}
                <tr>
                  <td><strong>{{l.lot_numero}}</strong> ({{l.id_lote}})</td>
                  <td>{{l.lot_fecha_caducidad}}</td>
                  <td>
                    <span class="badge-semaforo {{semaforoClass l.semaforo}}">
                      {{l.semaforo}}
                    </span>
                  </td>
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
                <th>Entrada</th>
                <th>Salida</th>
                <th>Saldo</th>
                <th>Detalle</th>
              </tr>
            </thead>
            <tbody>
              {{#each this.kardexMovimientos as |m|}}
                <tr>
                  <td>{{if m.fecha m.fecha "Base"}}</td>
                  <td><span class="kardex-badge kardex-inicial">{{m.tipo}}</span></td>
                  <td>{{m.entrada}}</td>
                  <td>{{m.salida}}</td>
                  <td><strong>{{m.saldo}}</strong></td>
                  <td>{{m.detalle}}</td>
                </tr>
              {{/each}}
            </tbody>
          </table>
        </div>
      </section>
    {{/if}}
  </template>
}
