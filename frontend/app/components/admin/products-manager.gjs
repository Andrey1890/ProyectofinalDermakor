import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import {
  assetUrl,
  formatMoney,
  sanitizeInput,
} from 'dermakor-ember/utils/dermakor';

const CATEGORIES = [
  'Exosomas',
  'Cuidado facial',
  'Limpieza',
  'Hidratación',
  'Protección solar',
  'Corporal / Reductores',
  'Metaloterapia',
  'Mascarillas',
  'Insumos médicos',
];

const WEBP_PRESETS = [
  { label: 'ExoFace Exosomas Facial', path: 'images/01_exoface.webp' },
  { label: 'ExoLumine Despigmentante', path: 'images/02_exolumine.webp' },
  { label: 'ExoBlemish Seborregulador', path: 'images/03_exoblemish.webp' },
  { label: 'ExoHair Exosomas Capilar', path: 'images/04_exohair.webp' },
  { label: 'Dermclar Plasmavit', path: 'images/05_dermclar_plasmavit.webp' },
  { label: 'Dermclar Face Antiedad', path: 'images/10_dermclar_face.webp' },
  { label: 'Método 3R Reparador', path: 'images/16_metodo_3r.webp' },
];

function isEq(a, b) {
  return String(a ?? '') === String(b ?? '');
}

function stockBadgeClass(stock) {
  const n = Number(stock || 0);
  if (n <= 0) return 'badge-estado-cancelado';
  if (n <= 5) return 'badge-estado-pendiente';
  return 'badge-estado-pagado';
}

export default class ProductsManager extends Component {
  @service api;
  @service catalog;

  @tracked searchQuery = '';
  @tracked filterCat = '';
  @tracked modalOpen = false;
  @tracked isSaving = false;
  @tracked modalError = '';

  @tracked editingProdId = '';
  @tracked editingProdNombre = '';
  @tracked prodNombre = '';
  @tracked prodMarca = 'Dermclar';
  @tracked prodCategoria = 'Cuidado facial';
  @tracked prodTipoUso = 'casa';
  @tracked prodPrecio = '';
  @tracked prodStock = '25';
  @tracked prodImagen = 'images/01_exoface.webp';
  @tracked prodSubtitulo = '';
  @tracked prodDescripcion = '';

  get filteredProducts() {
    const q = this.searchQuery.trim().toLowerCase();
    const cat = this.filterCat.trim().toLowerCase();
    return (this.args.products || []).filter((p) => {
      if (cat && !String(p.categoria || '').toLowerCase().includes(cat)) {
        return false;
      }
      if (!q) return true;
      const hay =
        `${p.id_producto_db || ''} ${p.id || ''} ${p.nombre || ''} ${p.marca || ''} ${p.categoria || ''}`.toLowerCase();
      return hay.includes(q);
    });
  }

  get currentPreviewSrc() {
    return assetUrl(this.prodImagen || 'images/01_exoface.webp');
  }

  updateSearch = (event) => {
    this.searchQuery = event.target.value;
  };

  updateFilterCat = (event) => {
    this.filterCat = event.target.value;
  };

  updateField = (field, event) => {
    this[field] = event.target.value;
    this.modalError = '';
  };

  selectPresetImage = (event) => {
    if (event.target.value) {
      this.prodImagen = event.target.value;
    }
  };

  openCreateModal = () => {
    this.editingProdId = '';
    this.editingProdNombre = '';
    this.prodNombre = '';
    this.prodMarca = 'Dermclar';
    this.prodCategoria = 'Cuidado facial';
    this.prodTipoUso = 'casa';
    this.prodPrecio = '';
    this.prodStock = '25';
    this.prodImagen = 'images/01_exoface.webp';
    this.prodSubtitulo = '';
    this.prodDescripcion = '';
    this.modalError = '';
    this.modalOpen = true;
  };

  openEditModal = (prod) => {
    this.editingProdId = prod.id_producto_db || prod.id || '';
    this.editingProdNombre = prod.nombre || '';
    this.prodNombre = prod.nombre || '';
    this.prodMarca = prod.marca || 'Dermclar';
    this.prodCategoria = prod.categoria || 'Cuidado facial';
    this.prodTipoUso = prod.tipoUso || 'casa';
    this.prodPrecio = String(Number(prod.precio || 0));
    this.prodStock = String(Number(prod.stock ?? 0));
    this.prodImagen = prod.imagen || 'images/01_exoface.webp';
    this.prodSubtitulo = prod.subtitulo || '';
    this.prodDescripcion = prod.descripcion || '';
    this.modalError = '';
    this.modalOpen = true;
  };

  closeModal = () => {
    if (this.isSaving) return;
    this.modalOpen = false;
    this.modalError = '';
  };

  saveProduct = async (event) => {
    event.preventDefault();
    this.modalError = '';

    const nombre = sanitizeInput(this.prodNombre);
    const marca = sanitizeInput(this.prodMarca) || 'Dermclar';
    const categoria = sanitizeInput(this.prodCategoria) || 'Cuidado facial';
    const precio = Number(this.prodPrecio);
    const stock = Number.parseInt(String(this.prodStock || '0'), 10);

    if (nombre.length < 3) {
      this.modalError = 'El nombre del producto debe tener al menos 3 caracteres.';
      return;
    }
    if (!Number.isFinite(precio) || precio <= 0) {
      this.modalError = 'Ingresa un precio PVP válido mayor a $0.00.';
      return;
    }
    if (!Number.isInteger(stock) || stock < 0) {
      this.modalError = 'El stock debe ser un número entero mayor o igual a 0.';
      return;
    }

    const payload = {
      nombre,
      marca,
      categoria,
      tipoUso: this.prodTipoUso || 'casa',
      precio,
      stock,
      imagen: sanitizeInput(this.prodImagen) || 'images/01_exoface.webp',
      subtitulo: sanitizeInput(this.prodSubtitulo),
      descripcion: sanitizeInput(this.prodDescripcion),
    };

    this.isSaving = true;
    try {
      if (this.editingProdId) {
        await this.api.request(
          `/api/productos/${encodeURIComponent(this.editingProdId)}`,
          { method: 'PUT', body: payload }
        );
        this.args.onNotify?.(
          `Producto "${nombre}" actualizado en Supabase (Stock disponible: ${stock} uds.) y publicado en el catálogo.`,
          true
        );
      } else {
        await this.api.request('/api/productos', {
          method: 'POST',
          body: payload,
        });
        this.args.onNotify?.(
          `Producto "${nombre}" creado (Stock: ${stock} uds.) y publicado en la tienda.`,
          true
        );
      }
      this.modalOpen = false;
      this.catalog.invalidateCache();
      await this.args.onReloadProducts?.();
    } catch (err) {
      this.modalError =
        err?.message || 'Error al guardar el producto en Supabase.';
    } finally {
      this.isSaving = false;
    }
  };

  requestDelete = (prod) => {
    const id = prod.id_producto_db || prod.id;
    this.args.onConfirm?.({
      title: 'Desactivar producto del catálogo',
      message: `¿Desactivar "${prod.nombre}"? Dejará de mostrarse en el catálogo público, pero su historial de compras y pedidos se conservará intacto.`,
      confirmLabel: 'Sí, desactivar',
      danger: true,
      onAccept: async () => {
        try {
          await this.api.request(`/api/productos/${encodeURIComponent(id)}`, {
            method: 'DELETE',
          });
          this.catalog.invalidateCache();
          this.args.onNotify?.(
            `Producto "${prod.nombre}" desactivado del catálogo público.`,
            true
          );
          await this.args.onReloadProducts?.();
        } catch (err) {
          this.args.onNotify?.(
            err?.message || 'Error al desactivar producto.',
            false
          );
        }
      },
    });
  };

  <template>
    <section aria-label="Catálogo publicado de productos">
      <div class="admin-toolbar">
        <div class="admin-toolbar-left">
          <h2 class="titulo-seccion-form u-m-0">
            Catálogo Publicado en Tienda ({{this.filteredProducts.length}})
          </h2>
          <p class="u-s-483e42 u-m-0">
            Paso 3: edita precios, fichas o stock FEFO con persistencia real en lote y verifica su publicación en vivo.
          </p>
        </div>
        <div class="admin-toolbar-actions">
          <button
            type="button"
            class="boton-secundario"
            {{on "click" @onReloadProducts}}
          >
            ↻ Recargar
          </button>
          <button
            type="button"
            id="btn-nuevo-producto-admin"
            class="boton-primario"
            {{on "click" this.openCreateModal}}
          >
            + Nuevo Producto
          </button>
        </div>
      </div>

      <div class="admin-filter-row dual">
        <div>
          <label for="filtro-prod-q" class="sr-only">Buscar producto en catálogo</label>
          <input
            id="filtro-prod-q"
            type="text"
            class="campo-control"
            placeholder="Buscar por nombre, código PRD, marca..."
            value={{this.searchQuery}}
            {{on "input" this.updateSearch}}
          />
        </div>
        <div>
          <label for="filtro-prod-cat" class="sr-only">Filtrar por categoría</label>
          <select
            id="filtro-prod-cat"
            class="campo-control"
            value={{this.filterCat}}
            {{on "change" this.updateFilterCat}}
          >
            <option value="" selected={{isEq "" this.filterCat}}>Todas las categorías</option>
            {{#each CATEGORIES as |cat|}}
              <option value={{cat}} selected={{isEq cat this.filterCat}}>{{cat}}</option>
            {{/each}}
          </select>
        </div>
      </div>

      <div class="tabla-admin-wrap">
        <table class="tabla-admin">
          <thead>
            <tr>
              <th>Producto</th>
              <th>Categoría</th>
              <th>Precio PVP</th>
              <th>Stock Disp.</th>
              <th>Estado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {{#each this.filteredProducts as |p|}}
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
                      <div class="u-s-483e42">
                        {{p.marca}} · <code>{{p.id_producto_db}}</code>
                      </div>
                    </div>
                  </div>
                </td>
                <td>{{p.categoria}}</td>
                <td>{{formatMoney p.precio}}</td>
                <td>
                  <span class="badge-estado {{stockBadgeClass p.stock}}">
                    {{p.stock}} uds.
                  </span>
                </td>
                <td>
                  <span class="badge-estado badge-estado-recibida">Publicado</span>
                </td>
                <td>
                  <div class="u-flex-gap-6">
                    <button
                      type="button"
                      class="btn-accion-sm btn-accion-primario"
                      {{on "click" (fn this.openEditModal p)}}
                    >
                      ✏️ Editar
                    </button>
                    <LinkTo @route="producto" @model={{p.id}} class="btn-accion-sm">
                      Ver ↗
                    </LinkTo>
                    <button
                      type="button"
                      class="btn-accion-sm peligro"
                      {{on "click" (fn this.requestDelete p)}}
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

      {{#if this.modalOpen}}
        <div class="admin-modal-backdrop" role="presentation">
          <div
            class="admin-modal-dialog wide"
            role="dialog"
            aria-modal="true"
            aria-labelledby="titulo-modal-producto"
          >
            <div class="admin-modal-header">
              <h3 id="titulo-modal-producto" class="u-m-0">
                {{#if this.editingProdId}}
                  Editando Producto · {{this.editingProdNombre}} ({{this.editingProdId}})
                {{else}}
                  Registrar y Publicar Nuevo Producto
                {{/if}}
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
                    list="lista-categorias-prod"
                    class="campo-control"
                    value={{this.prodCategoria}}
                    {{on "input" (fn this.updateField "prodCategoria")}}
                  />
                  <datalist id="lista-categorias-prod">
                    {{#each CATEGORIES as |cat|}}
                      <option value={{cat}}></option>
                    {{/each}}
                  </datalist>
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-uso">Línea / Tipo de uso</label>
                  <select
                    id="emb-prod-uso"
                    class="campo-control"
                    value={{this.prodTipoUso}}
                    {{on "change" (fn this.updateField "prodTipoUso")}}
                  >
                    <option value="casa" selected={{isEq "casa" this.prodTipoUso}}>Uso en casa</option>
                    <option value="profesional" selected={{isEq "profesional" this.prodTipoUso}}>Profesional / Cabina</option>
                  </select>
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
              </div>

              <div class="fila-formulario">
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-stock">Stock disponible en lotes FEFO *</label>
                  <input
                    id="emb-prod-stock"
                    type="number"
                    min="0"
                    class="campo-control"
                    value={{this.prodStock}}
                    required
                    {{on "input" (fn this.updateField "prodStock")}}
                  />
                </div>
                <div class="campo-grupo">
                  <label class="campo-etiqueta" for="emb-prod-preset">Imagen rápida WebP (opcional)</label>
                  <select
                    id="emb-prod-preset"
                    class="campo-control"
                    {{on "change" this.selectPresetImage}}
                  >
                    <option value="">Seleccionar imagen de referencia...</option>
                    {{#each WEBP_PRESETS as |preset|}}
                      <option value={{preset.path}}>{{preset.label}}</option>
                    {{/each}}
                  </select>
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
                    src={{this.currentPreviewSrc}}
                    class="admin-prod-thumb"
                    width="44"
                    height="44"
                    alt="Vista previa de producto"
                  />
                </div>
              </div>

              <div class="campo-grupo">
                <label class="campo-etiqueta" for="emb-prod-desc">Descripción clínica</label>
                <input
                  id="emb-prod-desc"
                  type="text"
                  class="campo-control"
                  placeholder="Descripción breve de beneficios y protocolo"
                  value={{this.prodDescripcion}}
                  {{on "input" (fn this.updateField "prodDescripcion")}}
                />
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
                  {{if this.isSaving "Guardando en Supabase..." (if this.editingProdId "Guardar Cambios y Publicar" "Crear y Publicar Producto")}}
                </button>
              </div>
            </form>
          </div>
        </div>
      {{/if}}
    </section>
  </template>
}
