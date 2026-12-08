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

function getFormVal(valuesObj, key) {
  if (!valuesObj || !key) return '';
  const v = valuesObj[key];
  return v === null || v === undefined ? '' : String(v);
}

function getFkOpts(fkLookup, slug) {
  return (fkLookup && fkLookup[slug]) || [];
}

function formatFkLabel(row, refCol) {
  const id = String(row?.[refCol] ?? '').trim();
  const label =
    row?.ciu_nombre ||
    row?.pai_nombre ||
    row?.prv_razon_social ||
    row?.pro_nombre ||
    row?.sed_nombre ||
    row?.cat_nombre ||
    row?.rol_nombre ||
    row?.dep_nombre ||
    (row?.cli_nombres
      ? `${row.cli_nombres} ${row.cli_apellidos || ''}`.trim()
      : '') ||
    (row?.emp_nombres
      ? `${row.emp_nombres} ${row.emp_apellidos || ''}`.trim()
      : '') ||
    row?.com_numero ||
    row?.ped_numero ||
    row?.oen_numero ||
    row?.osa_numero ||
    row?.aju_numero ||
    row?.des_codigo ||
    row?.lot_numero ||
    row?.usu_email ||
    '';
  return label ? `${label} (${id})` : id;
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

const GUIDED_TAB_SHORTCUTS = {
  proveedores: { tab: 'proveedores', label: 'Ir a 1. Proveedores →' },
  compras: { tab: 'compras', label: 'Ir a 2. Compras →' },
  productos: { tab: 'productos', label: 'Ir a 3. Catálogo →' },
  pedidos: { tab: 'pedidos-admin', label: 'Ir a 4. Pedidos →' },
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

  // CRUD dinamico en 30 Tablas
  @tracked recordModalOpen = false;
  @tracked editingRecordPk = '';
  @tracked formFields = [];
  @tracked formValues = {};
  @tracked fkLookup = {};
  @tracked isSavingRecord = false;
  @tracked recordModalError = '';

  constructor() {
    super(...arguments);
    if (this.args.mode === 'tablas') {
      this.loadEntitiesTab();
    } else {
      this.loadKardexSection();
    }
  }

  get selectedEntityMeta() {
    return (
      this.entitiesMeta.find((e) => e.slug === this.selectedEntitySlug) || null
    );
  }

  get isEntityWritable() {
    return (
      this.selectedEntityMeta?.mode === 'crud' &&
      this.selectedEntitySlug !== 'productos'
    );
  }

  get guidedTabShortcut() {
    return GUIDED_TAB_SHORTCUTS[this.selectedEntitySlug] || null;
  }

  get masterDetailCfg() {
    return MASTER_DETAIL_MAP[this.selectedEntitySlug] || null;
  }

  get filteredEntityRows() {
    let rows = this.entityRows;
    if (this.parentFilterCol && this.parentFilterVal) {
      rows = rows.filter(
        (r) =>
          String(r[this.parentFilterCol] || '').trim() === this.parentFilterVal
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

  updateFormField = (fieldName, event) => {
    this.formValues[fieldName] = event.target.value;
    this.recordModalError = '';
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

  _buildPkString(row) {
    const pks = this.selectedEntityMeta?.pk || [];
    return pks.map((k) => String(row?.[k] ?? '').trim()).join(':');
  }

  async _loadFkLookups(fields) {
    const fkConfigs = [];
    const seen = new Set();
    for (const f of fields) {
      if (f.fk?.slug && !seen.has(f.fk.slug)) {
        seen.add(f.fk.slug);
        fkConfigs.push(f.fk);
      }
    }
    if (fkConfigs.length === 0) {
      this.fkLookup = {};
      return;
    }

    const entries = await Promise.all(
      fkConfigs.map(async (fk) => {
        try {
          const res =
            fk.slug === 'productos'
              ? await this.catalog.loadProducts()
              : await this.api.request(`/api/v1/${encodeURIComponent(fk.slug)}?raw=true`);
          const list = Array.isArray(res) ? res : res?.data || [];
          const refCol = fk.slug === 'productos' ? 'id_producto_db' : fk.ref;
          const opts = list
            .map((item) => ({
              value: String(item?.[refCol] ?? '').trim(),
              label: formatFkLabel(item, refCol),
            }))
            .filter((o) => o.value);
          return [fk.slug, opts];
        } catch {
          return [fk.slug, []];
        }
      })
    );
    this.fkLookup = Object.fromEntries(entries);
  }

  _buildFormSchema({ isEdit, row = null }) {
    const meta = this.selectedEntityMeta;
    if (!meta) return [];
    const pkSet = new Set(meta.pk || []);
    const autoSinglePk = Boolean(meta.prefix && pkSet.size === 1);

    const descriptors = [];
    for (const f of meta.fields || []) {
      if (!isEdit && autoSinglePk && pkSet.has(f.name)) continue;
      if (f.hasDefault && f.kind === 'datetime') continue;

      const isPassword = f.name === 'usu_clave_hash';
      const isDate = f.kind === 'date';
      const isNum = f.kind === 'int' || f.kind === 'decimal';
      descriptors.push({
        name: f.name,
        label: isPassword
          ? isEdit
            ? 'Nueva contraseña (opcional al editar)'
            : 'Contraseña *'
          : f.name,
        readOnly: isEdit && pkSet.has(f.name),
        required: !f.optional && !(isEdit && isPassword) && !(isEdit && pkSet.has(f.name)),
        isFk: Boolean(f.fk?.slug),
        fkSlug: f.fk?.slug || '',
        inputType: isPassword
          ? 'password'
          : isDate
            ? 'date'
            : isNum
              ? 'number'
              : 'text',
        step: f.kind === 'decimal' ? '0.01' : f.kind === 'int' ? '1' : null,
      });
    }

    const initialValues = {};
    for (const d of descriptors) {
      if (isEdit && row) {
        let raw = row[d.name];
        if (d.name === 'usu_clave_hash') raw = '';
        if (d.inputType === 'date' && raw) raw = String(raw).slice(0, 10);
        initialValues[d.name] = raw === null || raw === undefined ? '' : String(raw);
      } else if (
        this.parentFilterCol &&
        this.parentFilterVal &&
        d.name === this.parentFilterCol
      ) {
        initialValues[d.name] = this.parentFilterVal;
      } else if (d.isFk) {
        const opts = this.fkLookup[d.fkSlug] || [];
        initialValues[d.name] = opts[0]?.value || '';
      } else {
        initialValues[d.name] = '';
      }
    }
    this.formValues = initialValues;
    return descriptors;
  }

  openCreateRecord = async () => {
    if (!this.isEntityWritable) return;
    this.recordModalError = '';
    this.editingRecordPk = '';
    await this._loadFkLookups(this.selectedEntityMeta?.fields || []);
    this.formFields = this._buildFormSchema({ isEdit: false });
    this.recordModalOpen = true;
  };

  openEditRecord = async (row) => {
    if (!this.isEntityWritable) return;
    this.recordModalError = '';
    this.editingRecordPk = this._buildPkString(row);
    await this._loadFkLookups(this.selectedEntityMeta?.fields || []);
    this.formFields = this._buildFormSchema({ isEdit: true, row });
    this.recordModalOpen = true;
  };

  closeRecordModal = () => {
    if (this.isSavingRecord) return;
    this.recordModalOpen = false;
    this.recordModalError = '';
  };

  saveEntityRecord = async (event) => {
    event.preventDefault();
    if (!this.selectedEntityMeta || this.isSavingRecord) return;
    this.recordModalError = '';

    const pkSet = new Set(this.selectedEntityMeta.pk || []);
    const payload = {};
    for (const d of this.formFields) {
      if (this.editingRecordPk && pkSet.has(d.name)) continue;
      const val = String(this.formValues[d.name] ?? '').trim();
      if (d.name === 'usu_clave_hash' && !val && this.editingRecordPk) {
        continue;
      }
      if (val !== '' || !d.required) {
        if (val !== '') payload[d.name] = val;
      }
    }

    this.isSavingRecord = true;
    try {
      const slug = this.selectedEntitySlug;
      if (this.editingRecordPk) {
        await this.api.request(
          `/api/v1/${encodeURIComponent(slug)}/${encodeURIComponent(this.editingRecordPk)}`,
          { method: 'PUT', body: payload }
        );
        this.args.onNotify?.(
          `Registro ${this.editingRecordPk} en ${this.selectedEntityMeta.table} actualizado correctamente.`,
          true
        );
      } else {
        await this.api.request(`/api/v1/${encodeURIComponent(slug)}`, {
          method: 'POST',
          body: payload,
        });
        this.args.onNotify?.(
          `Nuevo registro creado en ${this.selectedEntityMeta.table}.`,
          true
        );
      }
      this.recordModalOpen = false;
      await this.loadEntityRows(slug);
    } catch (err) {
      this.recordModalError =
        err?.message || 'Error al guardar registro en Supabase.';
    } finally {
      this.isSavingRecord = false;
    }
  };

  requestDeleteRecord = (row) => {
    const pk = this._buildPkString(row);
    const tableName = this.selectedEntityMeta?.table || this.selectedEntitySlug;
    this.args.onConfirm?.({
      title: `Eliminar registro en ${tableName}`,
      message: `¿Confirmas eliminar el registro "${pk}" de ${tableName}? Si existen relaciones dependientes en Supabase, se protegerá la integridad referencial.`,
      confirmLabel: 'Sí, eliminar',
      danger: true,
      onAccept: async () => {
        try {
          await this.api.request(
            `/api/v1/${encodeURIComponent(this.selectedEntitySlug)}/${encodeURIComponent(pk)}`,
            { method: 'DELETE' }
          );
          this.args.onNotify?.(
            `Registro "${pk}" eliminado de ${tableName}.`,
            true
          );
          await this.loadEntityRows(this.selectedEntitySlug);
        } catch (err) {
          this.args.onNotify?.(
            err?.message ||
              `No se pudo eliminar "${pk}" (posiblemente tiene registros relacionados).`,
            false
          );
        }
      },
    });
  };

  <template>
    {{#if (isEq @mode "tablas")}}
      <section aria-label="Explorador relacional de 30 tablas">
        <div class="caja-formulario u-s-7002f9">
          <div class="admin-toolbar u-mb-12">
            <div>
              <h2 class="titulo-seccion-form u-m-0">Explorador Relacional y CRUD (30 Tablas Prisma + Supabase)</h2>
              <p class="u-s-483e42 u-m-0">
                Crea, edita o elimina registros en cualquier tabla CRUD de Supabase, o salta directamente de Cabecera → Detalle.
              </p>
            </div>
            <div class="admin-toolbar-actions">
              {{#if this.guidedTabShortcut}}
                {{#if @onSwitchTab}}
                  <button
                    type="button"
                    class="boton-secundario"
                    {{on "click" (fn @onSwitchTab this.guidedTabShortcut.tab)}}
                  >
                    {{this.guidedTabShortcut.label}}
                  </button>
                {{/if}}
              {{/if}}
              <button
                type="button"
                class="boton-secundario"
                disabled={{this.isLoadingEntity}}
                {{on "click" this.loadEntitiesTab}}
              >
                {{if this.isLoadingEntity "Cargando..." "↻ Recargar tabla"}}
              </button>
              {{#if this.isEntityWritable}}
                <button
                  type="button"
                  id="btn-nuevo-registro-tabla"
                  class="boton-primario"
                  {{on "click" this.openCreateRecord}}
                >
                  + Nuevo Registro
                </button>
              {{/if}}
            </div>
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
                  <option value={{ent.slug}} selected={{isEq ent.slug this.selectedEntitySlug}}>
                    {{if ent.table ent.table ent.slug}} ({{ent.slug}})
                  </option>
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
                {{#if this.isEntityWritable}}
                  <th>Acciones</th>
                {{/if}}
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
                  {{#if this.isEntityWritable}}
                    <td>
                      <div class="u-flex-gap-6">
                        <button
                          type="button"
                          class="btn-accion-sm"
                          {{on "click" (fn this.openEditRecord row)}}
                        >
                          ✏️ Editar
                        </button>
                        <button
                          type="button"
                          class="btn-accion-sm peligro"
                          {{on "click" (fn this.requestDeleteRecord row)}}
                        >
                          Eliminar
                        </button>
                      </div>
                    </td>
                  {{/if}}
                </tr>
              {{/each}}
            </tbody>
          </table>
        </div>

        {{#if this.recordModalOpen}}
          <div class="admin-modal-backdrop" role="presentation">
            <div
              class="admin-modal-dialog"
              role="dialog"
              aria-modal="true"
              aria-labelledby="titulo-modal-registro-tabla"
            >
              <div class="admin-modal-header">
                <h3 id="titulo-modal-registro-tabla" class="u-m-0">
                  {{#if this.editingRecordPk}}
                    Editar {{this.selectedEntityMeta.table}} · {{this.editingRecordPk}}
                  {{else}}
                    Nuevo Registro en {{this.selectedEntityMeta.table}}
                  {{/if}}
                </h3>
                <button
                  type="button"
                  class="btn-accion-sm"
                  aria-label="Cerrar modal"
                  {{on "click" this.closeRecordModal}}
                >
                  ✕
                </button>
              </div>

              {{#if this.recordModalError}}
                <div class="admin-alert-err u-mb-12" role="alert">
                  {{this.recordModalError}}
                </div>
              {{/if}}

              <form {{on "submit" this.saveEntityRecord}}>
                {{#each this.formFields key="name" as |field|}}
                  <div class="campo-grupo">
                    <label class="campo-etiqueta" for="dyn-{{field.name}}">
                      {{field.label}}{{if field.required " *"}}
                    </label>
                    {{#if field.isFk}}
                      <select
                        id="dyn-{{field.name}}"
                        class="campo-control"
                        value={{getFormVal this.formValues field.name}}
                        disabled={{field.readOnly}}
                        required={{field.required}}
                        {{on "change" (fn this.updateFormField field.name)}}
                      >
                        {{#each (getFkOpts this.fkLookup field.fkSlug) as |opt|}}
                          <option
                            value={{opt.value}}
                            selected={{isEq opt.value (getFormVal this.formValues field.name)}}
                          >
                            {{opt.label}}
                          </option>
                        {{/each}}
                      </select>
                    {{else}}
                      <input
                        id="dyn-{{field.name}}"
                        type={{field.inputType}}
                        step={{field.step}}
                        class="campo-control"
                        value={{getFormVal this.formValues field.name}}
                        readonly={{field.readOnly}}
                        required={{field.required}}
                        {{on "input" (fn this.updateFormField field.name)}}
                      />
                    {{/if}}
                  </div>
                {{/each}}

                <div class="admin-modal-footer">
                  <button
                    type="button"
                    class="boton-secundario"
                    disabled={{this.isSavingRecord}}
                    {{on "click" this.closeRecordModal}}
                  >
                    Cancelar
                  </button>
                  <button
                    type="submit"
                    class="boton-primario"
                    disabled={{this.isSavingRecord}}
                  >
                    {{if this.isSavingRecord "Guardando..." (if this.editingRecordPk "Guardar Cambios" "Crear Registro")}}
                  </button>
                </div>
              </form>
            </div>
          </div>
        {{/if}}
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
