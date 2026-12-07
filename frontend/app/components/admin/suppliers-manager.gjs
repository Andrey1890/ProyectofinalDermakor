import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { sanitizeInput } from 'dermakor-ember/utils/dermakor';

function isEq(a, b) {
  return String(a ?? '') === String(b ?? '');
}

export default class SuppliersManager extends Component {
  @service api;

  @tracked proveedores = [];
  @tracked ciudades = [];
  @tracked isLoading = false;
  @tracked isSaving = false;
  @tracked searchQuery = '';

  @tracked modalOpen = false;
  @tracked editingId = '';
  @tracked prvRazonSocial = '';
  @tracked prvRuc = '';
  @tracked idCiudad = 'CIU0000001';
  @tracked prvTelefono = '';
  @tracked prvEmail = '';
  @tracked modalError = '';

  constructor() {
    super(...arguments);
    this.loadData();
  }

  get filteredProveedores() {
    const q = this.searchQuery.trim().toLowerCase();
    if (!q) return this.proveedores;
    return this.proveedores.filter((p) => {
      const hay =
        `${p.id_proveedor || ''} ${p.prv_razon_social || ''} ${p.prv_ruc || ''} ${p.prv_email || ''} ${p.prv_telefono || ''} ${this.cityName(p.id_ciudad)}`.toLowerCase();
      return hay.includes(q);
    });
  }

  cityName = (idCiudad) => {
    const target = String(idCiudad || '').trim();
    const hit = this.ciudades.find(
      (c) => String(c.id_ciudad || '').trim() === target
    );
    return hit?.ciu_nombre || target || '—';
  };

  loadData = async () => {
    this.isLoading = true;
    try {
      const [provRes, ciuRes] = await Promise.all([
        this.api.request('/api/v1/proveedores?raw=true'),
        this.api.request('/api/v1/ciudades?raw=true').catch(() => []),
      ]);
      this.proveedores = Array.isArray(provRes)
        ? provRes
        : provRes?.data || [];
      this.ciudades = Array.isArray(ciuRes) ? ciuRes : ciuRes?.data || [];
    } catch (err) {
      this.args.onNotify?.(
        err?.message || 'Error al cargar la lista de proveedores.',
        false
      );
    } finally {
      this.isLoading = false;
    }
  };

  updateSearch = (event) => {
    this.searchQuery = event.target.value;
  };

  updateField = (field, event) => {
    let val = event.target.value;
    if (field === 'prvRuc') {
      val = String(val || '')
        .replace(/\D/g, '')
        .slice(0, 13);
      event.target.value = val;
    } else if (field === 'prvTelefono') {
      val = String(val || '')
        .replace(/[^\d+\-() ]/g, '')
        .slice(0, 15);
      event.target.value = val;
    }
    this[field] = val;
    this.modalError = '';
  };

  openCreateModal = () => {
    this.editingId = '';
    this.prvRazonSocial = '';
    this.prvRuc = '';
    this.idCiudad = this.ciudades[0]?.id_ciudad || 'CIU0000001';
    this.prvTelefono = '';
    this.prvEmail = '';
    this.modalError = '';
    this.modalOpen = true;
  };

  openEditModal = (prov) => {
    this.editingId = prov.id_proveedor || '';
    this.prvRazonSocial = prov.prv_razon_social || '';
    this.prvRuc = prov.prv_ruc || '';
    this.idCiudad = prov.id_ciudad || this.ciudades[0]?.id_ciudad || 'CIU0000001';
    this.prvTelefono = prov.prv_telefono || '';
    this.prvEmail = prov.prv_email || '';
    this.modalError = '';
    this.modalOpen = true;
  };

  closeModal = () => {
    if (this.isSaving) return;
    this.modalOpen = false;
    this.modalError = '';
  };

  saveSupplier = async (event) => {
    event.preventDefault();
    this.modalError = '';

    const razon = sanitizeInput(this.prvRazonSocial).slice(0, 100);
    const ruc = String(this.prvRuc || '').replace(/\D/g, '');
    const tel = sanitizeInput(this.prvTelefono).slice(0, 15);
    const email = sanitizeInput(this.prvEmail).toLowerCase().slice(0, 100);

    if (razon.length < 3) {
      this.modalError = 'Ingresa la razón social del proveedor (mínimo 3 caracteres).';
      return;
    }
    if (!/^\d{10}(\d{3})?$/.test(ruc)) {
      this.modalError = 'El RUC o C.I. del proveedor debe tener 10 o 13 dígitos.';
      return;
    }
    if (tel.length < 7) {
      this.modalError = 'Ingresa un teléfono de contacto válido.';
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) {
      this.modalError = 'Ingresa un correo electrónico válido.';
      return;
    }

    const payload = {
      id_ciudad: this.idCiudad || 'CIU0000001',
      prv_ruc: ruc,
      prv_razon_social: razon,
      prv_telefono: tel,
      prv_email: email,
    };

    this.isSaving = true;
    try {
      if (this.editingId) {
        await this.api.request(
          `/api/v1/proveedores/${encodeURIComponent(this.editingId)}`,
          { method: 'PUT', body: payload }
        );
        this.args.onNotify?.(
          `Proveedor "${razon}" (${this.editingId}) actualizado correctamente.`,
          true
        );
      } else {
        const created = await this.api.request('/api/v1/proveedores', {
          method: 'POST',
          body: payload,
        });
        const newId = created?.data?.id_proveedor || created?.id_proveedor || '';
        this.args.onNotify?.(
          `Proveedor "${razon}" ${newId ? `(${newId}) ` : ''}creado. Ya puedes usarlo para registrar compras.`,
          true
        );
      }
      this.modalOpen = false;
      await this.loadData();
    } catch (err) {
      this.modalError =
        err?.message || 'No se pudo guardar el proveedor en Supabase.';
    } finally {
      this.isSaving = false;
    }
  };

  requestDelete = (prov) => {
    this.args.onConfirm?.({
      title: 'Eliminar proveedor',
      message: `¿Deseas eliminar al proveedor "${prov.prv_razon_social}" (${prov.id_proveedor})? Si ya tiene compras asociadas, PostgreSQL protegerá la integridad referencial.`,
      confirmLabel: 'Sí, eliminar proveedor',
      danger: true,
      onAccept: async () => {
        try {
          await this.api.request(
            `/api/v1/proveedores/${encodeURIComponent(prov.id_proveedor)}`,
            { method: 'DELETE' }
          );
          this.args.onNotify?.(
            `Proveedor "${prov.prv_razon_social}" eliminado correctamente.`,
            true
          );
          await this.loadData();
        } catch (err) {
          this.args.onNotify?.(
            err?.message ||
              'No se puede eliminar este proveedor porque tiene órdenes de compra registradas.',
            false
          );
        }
      },
    });
  };

  <template>
    <section aria-label="Gestión de proveedores">
      <div class="admin-toolbar">
        <div class="admin-toolbar-left">
          <h2 class="titulo-seccion-form u-m-0">
            Directorio de Proveedores ({{this.filteredProveedores.length}})
          </h2>
          <p class="u-s-483e42 u-m-0">
            Paso 1 del flujo comercial: registra y administra los laboratorios o distribuidores antes de emitir órdenes de compra.
          </p>
        </div>
        <div class="admin-toolbar-actions">
          <button
            type="button"
            class="boton-secundario"
            disabled={{this.isLoading}}
            {{on "click" this.loadData}}
          >
            {{if this.isLoading "Actualizando..." "↻ Recargar"}}
          </button>
          <button
            type="button"
            id="btn-nuevo-proveedor"
            class="boton-primario"
            {{on "click" this.openCreateModal}}
          >
            + Nuevo Proveedor
          </button>
        </div>
      </div>

      <div class="admin-filter-row">
        <label for="filtro-proveedores" class="sr-only">Buscar proveedor</label>
        <input
          id="filtro-proveedores"
          type="text"
          class="campo-control"
          placeholder="Buscar por razón social, RUC, email o ciudad..."
          value={{this.searchQuery}}
          {{on "input" this.updateSearch}}
        />
      </div>

      <div class="tabla-admin-wrap">
        <table class="tabla-admin">
          <thead>
            <tr>
              <th>ID</th>
              <th>Razón Social</th>
              <th>RUC</th>
              <th>Ciudad</th>
              <th>Teléfono</th>
              <th>Correo</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {{#if this.isLoading}}
              <tr>
                <td colspan="7" class="u-text-center u-col-muted">Cargando proveedores desde Supabase...</td>
              </tr>
            {{else if this.filteredProveedores.length}}
              {{#each this.filteredProveedores as |prov|}}
                <tr>
                  <td><code>{{prov.id_proveedor}}</code></td>
                  <td><strong>{{prov.prv_razon_social}}</strong></td>
                  <td>{{prov.prv_ruc}}</td>
                  <td>{{this.cityName prov.id_ciudad}}</td>
                  <td>{{prov.prv_telefono}}</td>
                  <td>{{prov.prv_email}}</td>
                  <td>
                    <div class="u-flex-gap-6">
                      <button
                        type="button"
                        class="btn-accion-sm"
                        {{on "click" (fn this.openEditModal prov)}}
                      >
                        ✏️ Editar
                      </button>
                      {{#if @onCreatePurchaseForSupplier}}
                        <button
                          type="button"
                          class="btn-accion-sm btn-accion-primario"
                          {{on "click" (fn @onCreatePurchaseForSupplier prov.id_proveedor)}}
                        >
                          + Compra
                        </button>
                      {{/if}}
                      <button
                        type="button"
                        class="btn-accion-sm peligro"
                        {{on "click" (fn this.requestDelete prov)}}
                      >
                        Eliminar
                      </button>
                    </div>
                  </td>
                </tr>
              {{/each}}
            {{else}}
              <tr>
                <td colspan="7" class="u-text-center u-col-muted">
                  No se encontraron proveedores que coincidan con el filtro.
                </td>
              </tr>
            {{/if}}
          </tbody>
        </table>
      </div>

      {{#if this.modalOpen}}
        <div class="admin-modal-backdrop" role="presentation">
          <div
            class="admin-modal-dialog"
            role="dialog"
            aria-modal="true"
            aria-labelledby="titulo-modal-proveedor"
          >
            <div class="admin-modal-header">
              <h3 id="titulo-modal-proveedor" class="u-m-0">
                {{if this.editingId "Editar Proveedor" "Registrar Nuevo Proveedor"}}
              </h3>
              <button
                type="button"
                class="btn-accion-sm"
                aria-label="Cerrar modal"
                {{on "click" this.closeModal}}
              >
                ✕
              </button>
            </div>

            {{#if this.modalError}}
              <div class="admin-alert-err u-mb-12" role="alert">
                {{this.modalError}}
              </div>
            {{/if}}

            <form {{on "submit" this.saveSupplier}}>
              <div class="campo-grupo">
                <label class="campo-etiqueta" for="prov-razon">Razón social / Nombre comercial *</label>
                <input
                  id="prov-razon"
                  type="text"
                  class="campo-control"
                  placeholder="Ej: Laboratorios Dermclar Ecuador S.A."
                  value={{this.prvRazonSocial}}
                  required
                  {{on "input" (fn this.updateField "prvRazonSocial")}}
                />
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="prov-ruc">RUC / Cédula (10 o 13 dígitos) *</label>
                  <input
                    id="prov-ruc"
                    type="text"
                    class="campo-control"
                    inputmode="numeric"
                    maxlength="13"
                    placeholder="1792464939001"
                    value={{this.prvRuc}}
                    required
                    {{on "input" (fn this.updateField "prvRuc")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="prov-ciudad">Ciudad *</label>
                  <select
                    id="prov-ciudad"
                    class="campo-control"
                    value={{this.idCiudad}}
                    {{on "change" (fn this.updateField "idCiudad")}}
                  >
                    {{#each this.ciudades as |c|}}
                      <option value={{c.id_ciudad}} selected={{isEq c.id_ciudad this.idCiudad}}>{{c.ciu_nombre}}</option>
                    {{/each}}
                  </select>
                </div>
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="prov-tel">Teléfono *</label>
                  <input
                    id="prov-tel"
                    type="text"
                    class="campo-control"
                    placeholder="022456789"
                    value={{this.prvTelefono}}
                    required
                    {{on "input" (fn this.updateField "prvTelefono")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="prov-email">Correo electrónico *</label>
                  <input
                    id="prov-email"
                    type="email"
                    class="campo-control"
                    placeholder="ventas@proveedor.com"
                    value={{this.prvEmail}}
                    required
                    {{on "input" (fn this.updateField "prvEmail")}}
                  />
                </div>
              </div>

              <div class="admin-modal-footer">
                <button
                  type="button"
                  class="boton-secundario"
                  disabled={{this.isSaving}}
                  {{on "click" this.closeModal}}
                >
                  Cancelar
                </button>
                <button type="submit" class="boton-primario" disabled={{this.isSaving}}>
                  {{if this.isSaving "Guardando en Supabase..." (if this.editingId "Guardar cambios" "Crear Proveedor")}}
                </button>
              </div>
            </form>
          </div>
        </div>
      {{/if}}
    </section>
  </template>
}
