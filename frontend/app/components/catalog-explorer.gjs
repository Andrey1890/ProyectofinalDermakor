import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import ProductCard from 'dermakor-ember/components/product-card';

const CATEGORIES = [
  { value: 'Exosomas', label: 'Exosomas' },
  { value: 'Limpieza', label: 'Limpieza' },
  { value: 'Hidratación', label: 'Hidratación' },
  { value: 'Cuidado facial', label: 'Cuidado facial' },
  { value: 'Protección solar', label: 'Protección solar' },
  { value: 'Corporal', label: 'Corporal / Reductores' },
  { value: 'Metaloterapia', label: 'Metaloterapia' },
  { value: 'Mascarillas', label: 'Mascarillas' },
  { value: 'Insumos', label: 'Insumos médicos' },
];

const BRANDS = ['Dermclar', 'Medical Skin'];
const PER_PAGE = 8;

function isChecked(selectedList, val) {
  return Array.isArray(selectedList) && selectedList.includes(val);
}

function isLessThan(idx, limit) {
  return Number(idx) < Number(limit);
}

function isEq(a, b) {
  return a === b;
}

export default class CatalogExplorer extends Component {
  @tracked filtersOpenMobile = false;
  _priceTimer = null;

  get isUsoLocked() {
    return Boolean(this.args.fixedUso);
  }

  get selectedUsos() {
    if (this.args.fixedUso) return [this.args.fixedUso];
    return String(this.args.uso || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
  }

  get selectedBrands() {
    return String(this.args.marca || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
  }

  get selectedCategories() {
    return String(this.args.cat || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
  }

  get filteredProducts() {
    const q = String(this.args.q || '')
      .trim()
      .toLowerCase();
    const minVal =
      this.args.min !== '' && this.args.min != null
        ? Number(this.args.min)
        : null;
    const maxVal =
      this.args.max !== '' && this.args.max != null
        ? Number(this.args.max)
        : null;
    const usos = this.selectedUsos;
    const brands = this.selectedBrands;
    const cats = this.selectedCategories;

    const list = (this.args.products || []).filter((p) => {
      if (q) {
        const hay =
          `${p.nombre || ''} ${p.marca || ''} ${p.categoria || ''} ${p.subtitulo || ''} ${p.descripcion || ''}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      if (usos.length > 0 && !usos.includes(p.tipoUso)) {
        return false;
      }
      if (brands.length > 0 && !brands.includes(p.marca)) {
        return false;
      }
      if (cats.length > 0) {
        const cat = String(p.categoria || '').toLowerCase();
        const hit = cats.some((c) => cat.includes(c.toLowerCase()));
        if (!hit) return false;
      }
      const price = Number(p.precio || 0);
      if (minVal !== null && Number.isFinite(minVal) && price < minVal) {
        return false;
      }
      if (maxVal !== null && Number.isFinite(maxVal) && price > maxVal) {
        return false;
      }
      return true;
    });

    const orden = this.args.orden || 'recomendados';
    const sorted = [...list];
    if (orden === 'menor-precio') {
      sorted.sort((a, b) => Number(a.precio || 0) - Number(b.precio || 0));
    } else if (orden === 'mayor-precio') {
      sorted.sort((a, b) => Number(b.precio || 0) - Number(a.precio || 0));
    } else if (orden === 'nombre') {
      sorted.sort((a, b) =>
        String(a.nombre || '').localeCompare(String(b.nombre || ''))
      );
    }
    return sorted;
  }

  get currentPage() {
    const p = Number.parseInt(this.args.page || '1', 10);
    return Number.isFinite(p) && p >= 1 ? Math.min(p, this.totalPages) : 1;
  }

  get totalPages() {
    return Math.max(1, Math.ceil(this.filteredProducts.length / PER_PAGE));
  }

  get paginatedProducts() {
    const start = (this.currentPage - 1) * PER_PAGE;
    return this.filteredProducts.slice(start, start + PER_PAGE);
  }

  get pageNumbers() {
    const pages = [];
    for (let i = 1; i <= this.totalPages; i += 1) {
      pages.push(i);
    }
    return pages;
  }

  get hasPrev() {
    return this.currentPage > 1;
  }

  get hasNext() {
    return this.currentPage < this.totalPages;
  }

  get activeTags() {
    const tags = [];
    if (this.args.q) {
      tags.push({ type: 'q', value: this.args.q, label: `Búsqueda: "${this.args.q}"` });
    }
    if (!this.isUsoLocked) {
      for (const u of this.selectedUsos) {
        tags.push({
          type: 'uso',
          value: u,
          label: u === 'casa' ? 'Uso en casa' : 'Profesional',
        });
      }
    }
    for (const m of this.selectedBrands) {
      tags.push({ type: 'marca', value: m, label: m });
    }
    for (const c of this.selectedCategories) {
      tags.push({ type: 'cat', value: c, label: c });
    }
    return tags;
  }

  toggleMobileFilters = () => {
    this.filtersOpenMobile = !this.filtersOpenMobile;
  };

  toggleFilter = (paramName, value) => {
    const current = String(this.args[paramName] || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    const next = current.includes(value)
      ? current.filter((v) => v !== value)
      : [...current, value];
    this.args.onUpdateParams({
      [paramName]: next.length > 0 ? next.join(',') : null,
      page: 1,
    });
  };

  removeTag = (tag) => {
    if (tag.type === 'q') {
      this.args.onUpdateParams({ q: null, page: 1 });
      return;
    }
    this.toggleFilter(tag.type, tag.value);
  };

  handlePriceInput = (paramName, event) => {
    const val = event.target.value;
    if (this._priceTimer) window.clearTimeout(this._priceTimer);
    this._priceTimer = window.setTimeout(() => {
      this.args.onUpdateParams({
        [paramName]: val !== '' ? val : null,
        page: 1,
      });
    }, 180);
  };

  handleSortChange = (event) => {
    this.args.onUpdateParams({ orden: event.target.value, page: 1 });
  };

  goToPage = (p) => {
    this.args.onUpdateParams({ page: p });
    if (typeof window !== 'undefined') {
      window.scrollTo({ top: 0, behavior: 'smooth' });
    }
  };

  prevPage = () => {
    if (this.hasPrev) this.goToPage(this.currentPage - 1);
  };

  nextPage = () => {
    if (this.hasNext) this.goToPage(this.currentPage + 1);
  };

  clearAll = () => {
    this.args.onUpdateParams({
      q: null,
      cat: null,
      uso: null,
      marca: null,
      min: null,
      max: null,
      orden: 'recomendados',
      page: 1,
    });
  };

  willDestroy() {
    super.willDestroy();
    if (this._priceTimer) window.clearTimeout(this._priceTimer);
  }

  <template>
    <div class="layout-catalogo">
      <aside class="sidebar-filtros" aria-label="Filtros de catálogo">
        <button
          type="button"
          class="btn-filtros-movil"
          aria-expanded={{if this.filtersOpenMobile "true" "false"}}
          {{on "click" this.toggleMobileFilters}}
        >
          <span>Filtrar productos</span>
          <span>{{if this.filtersOpenMobile "Ocultar ▲" "Mostrar ▼"}}</span>
        </button>

        <div
          class="filtros-body-collapsible {{unless this.filtersOpenMobile 'cerrado-movil'}}"
        >
          <div class="sidebar-cabecera">
            <h2 class="sidebar-titulo u-s-e2b74b">Filtrar productos</h2>
            <button
              type="button"
              class="enlace-limpiar-filtros"
              {{on "click" this.clearAll}}
            >
              Limpiar
            </button>
          </div>

          {{#unless this.isUsoLocked}}
            <div class="grupo-filtro">
              <h3 class="titulo-grupo-filtro u-s-f4ff17">Tipo de uso</h3>
              <label class="opcion-filtro" for="filtro-uso-casa">
                <input
                  type="checkbox"
                  id="filtro-uso-casa"
                  checked={{isChecked this.selectedUsos "casa"}}
                  {{on "change" (fn this.toggleFilter "uso" "casa")}}
                />
                <span>Uso en casa</span>
              </label>
              <label class="opcion-filtro" for="filtro-uso-pro">
                <input
                  type="checkbox"
                  id="filtro-uso-pro"
                  checked={{isChecked this.selectedUsos "profesional"}}
                  {{on "change" (fn this.toggleFilter "uso" "profesional")}}
                />
                <span>Profesional</span>
              </label>
            </div>
          {{/unless}}

          <div class="grupo-filtro">
            <h3 class="titulo-grupo-filtro u-s-f4ff17">Marca</h3>
            {{#each BRANDS as |brand|}}
              <label class="opcion-filtro">
                <input
                  type="checkbox"
                  checked={{isChecked this.selectedBrands brand}}
                  {{on "change" (fn this.toggleFilter "marca" brand)}}
                />
                <span>{{brand}}</span>
              </label>
            {{/each}}
          </div>

          <div class="grupo-filtro">
            <h3 class="titulo-grupo-filtro u-s-f4ff17">Categoría</h3>
            {{#each CATEGORIES as |catObj|}}
              <label class="opcion-filtro">
                <input
                  type="checkbox"
                  checked={{isChecked this.selectedCategories catObj.value}}
                  {{on "change" (fn this.toggleFilter "cat" catObj.value)}}
                />
                <span>{{catObj.label}}</span>
              </label>
            {{/each}}
          </div>

          <div class="grupo-filtro u-s-211a04">
            <h3 class="titulo-grupo-filtro u-s-f4ff17">Rango de precio ($)</h3>
            <div class="rango-precios-box">
              <label for="filtro-precio-min" class="sr-only">Precio mínimo en dólares</label>
              <input
                type="number"
                id="filtro-precio-min"
                class="input-precio"
                placeholder="Min"
                min="0"
                value={{@min}}
                {{on "input" (fn this.handlePriceInput "min")}}
              />
              <span>-</span>
              <label for="filtro-precio-max" class="sr-only">Precio máximo en dólares</label>
              <input
                type="number"
                id="filtro-precio-max"
                class="input-precio"
                placeholder="Max"
                min="0"
                value={{@max}}
                {{on "input" (fn this.handlePriceInput "max")}}
              />
            </div>
          </div>
        </div>
      </aside>

      <section class="seccion-resultados-catalogo">
        <div class="cabecera-resultados">
          <h2 class="u-s-31637a" id="contador-catalogo">
            {{#if @isLoading}}
              Cargando catálogo...
            {{else}}
              {{this.filteredProducts.length}} productos encontrados
            {{/if}}
          </h2>
          <div>
            <label class="u-s-97fb77" for="selector-orden-catalogo">
              Ordenar por:
            </label>
            <select
              id="selector-orden-catalogo"
              class="selector-orden"
              value={{@orden}}
              {{on "change" this.handleSortChange}}
            >
              <option value="recomendados" selected={{isEq @orden "recomendados"}}>Recomendados</option>
              <option value="menor-precio" selected={{isEq @orden "menor-precio"}}>Precio: menor a mayor</option>
              <option value="mayor-precio" selected={{isEq @orden "mayor-precio"}}>Precio: mayor a menor</option>
              <option value="nombre" selected={{isEq @orden "nombre"}}>Nombre (A - Z)</option>
            </select>
          </div>
        </div>

        {{#if this.activeTags.length}}
          <div class="etiquetas-activas">
            {{#each this.activeTags as |tag|}}
              <span class="tag-filtro-activo">
                {{tag.label}}
                <button
                  type="button"
                  aria-label="Quitar filtro {{tag.label}}"
                  {{on "click" (fn this.removeTag tag)}}
                >
                  ×
                </button>
              </span>
            {{/each}}
          </div>
        {{/if}}

        {{#if this.paginatedProducts.length}}
          <div class="productos-grid" id="grid-productos-catalogo">
            {{#each this.paginatedProducts as |prod idx|}}
              <ProductCard @product={{prod}} @eager={{isLessThan idx 4}} />
            {{/each}}
          </div>
        {{else}}
          <div class="carrito-vacio-bloque u-s-a74fc8">
            <h3 class="u-s-7b0df5">
              No encontramos productos con esos filtros
            </h3>
            <p class="u-s-c71807">
              Prueba limpiando algunos filtros o buscando otro término clínico.
            </p>
            <button type="button" class="boton-primario" {{on "click" this.clearAll}}>
              Mostrar todos los productos
            </button>
          </div>
        {{/if}}

        {{#if this.hasNext}}
          {{! Paginación visible cuando hay > 1 página }}
        {{/if}}
        {{#if (isLessThan 1 this.totalPages)}}
          <nav class="paginacion-contenedor" aria-label="Paginación de catálogo">
            {{#if this.hasPrev}}
              <button
                type="button"
                class="boton-paginacion"
                {{on "click" this.prevPage}}
              >
                Anterior
              </button>
            {{/if}}
            {{#each this.pageNumbers as |num|}}
              <button
                type="button"
                class="boton-paginacion {{if (isEq this.currentPage num) 'activo'}}"
                aria-current={{if (isEq this.currentPage num) "page" "false"}}
                {{on "click" (fn this.goToPage num)}}
              >
                {{num}}
              </button>
            {{/each}}
            {{#if this.hasNext}}
              <button
                type="button"
                class="boton-paginacion"
                {{on "click" this.nextPage}}
              >
                Siguiente
              </button>
            {{/if}}
          </nav>
        {{/if}}
      </section>
    </div>
  </template>
}
