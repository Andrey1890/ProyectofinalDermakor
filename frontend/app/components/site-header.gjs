import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';

export default class SiteHeader extends Component {
  @service auth;
  @service cart;
  @service router;

  @tracked searchText = '';

  handleSearchInput = (event) => {
    const val = event.target.value;
    this.searchText = val;
    const route = this.router.currentRouteName;
    // Solo limpiar automáticamente si el usuario vacía el campo estando en catálogo
    if (
      val.trim() === '' &&
      (route === 'catalogo' ||
        route === 'uso-en-casa' ||
        route === 'profesional')
    ) {
      this.router.transitionTo(route, {
        queryParams: { q: undefined, page: 1 },
      });
    }
  };

  clearSearch = () => {
    this.searchText = '';
    const route = this.router.currentRouteName;
    if (
      route === 'catalogo' ||
      route === 'uso-en-casa' ||
      route === 'profesional'
    ) {
      this.router.transitionTo(route, {
        queryParams: { q: undefined, page: 1 },
      });
    }
  };

  submitSearch = (event) => {
    event.preventDefault();
    const q = this.searchText.trim();
    const route = this.router.currentRouteName;
    const targetRoute =
      route === 'uso-en-casa' || route === 'profesional' ? route : 'catalogo';
    this.router.transitionTo(targetRoute, {
      queryParams: { q: q || undefined, page: 1 },
    });
    if (typeof document !== 'undefined') {
      window.setTimeout(() => {
        const el = document.getElementById('catalogo-resultados');
        if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
      }, 120);
    }
  };

  <template>
    <header class="encabezado-sitio">
      <div class="contenedor">
        <div class="barra-superior">
          <LinkTo @route="index" class="logo-marca">DERMAKOR</LinkTo>

          <nav class="navegacion-principal" aria-label="Navegación principal">
            <LinkTo @route="index" class="enlace-nav">Inicio</LinkTo>
            <LinkTo @route="catalogo" class="enlace-nav">Catálogo</LinkTo>
            <LinkTo @route="uso-en-casa" class="enlace-nav">Uso en casa</LinkTo>
            <LinkTo @route="profesional" class="enlace-nav">Profesional</LinkTo>
            <LinkTo @route="ayuda" class="enlace-nav">Ayuda</LinkTo>
          </nav>

          <div class="acciones-encabezado">
            <div id="widget-usuario-header">
              {{#if this.auth.isAuthenticated}}
                <div class="usuario-logeado-badge">
                  <span class="usuario-nombre-header">👤 {{this.auth.displayName}}</span>
                  {{#if this.auth.isAdmin}}
                    <span class="badge-rol-usuario badge-rol-admin">Admin</span>
                    <LinkTo @route="admin" class="boton-panel-admin">⚙️ Gestión</LinkTo>
                  {{else}}
                    <span class="badge-rol-usuario badge-rol-user">Cliente</span>
                    <LinkTo @route="admin" class="btn-cerrar-sesion">📦 Mis Pedidos</LinkTo>
                  {{/if}}
                  <button
                    type="button"
                    class="btn-cerrar-sesion"
                    aria-label="Cerrar sesión"
                    {{on "click" this.auth.logout}}
                  >
                    Cerrar sesión
                  </button>
                </div>
              {{else}}
                <button
                  type="button"
                  class="boton-iniciar-sesion"
                  {{on "click" (fn this.auth.openModal "login" null)}}
                >
                  <span aria-hidden="true">👤</span> Iniciar Sesión / Registrarse
                </button>
              {{/if}}
            </div>

            <LinkTo @route="carrito" class="boton-carrito">
              <span class="icono-bolsa" aria-hidden="true">🛍️</span>
              <span>Carrito</span>
              <span class="contador-carrito">{{this.cart.totalItems}}</span>
            </LinkTo>
          </div>
        </div>
      </div>

      <div class="barra-busqueda-wrap">
        <div class="contenedor">
          <form class="formulario-busqueda" role="search" {{on "submit" this.submitSearch}}>
            <label for="input-busqueda-global" class="sr-only">
              Buscar productos por nombre, línea o principio activo
            </label>
            <input
              type="text"
              id="input-busqueda-global"
              class="campo-busqueda"
              value={{this.searchText}}
              placeholder="Escribe el nombre o línea (ej: ExoFace, Ácido Hialurónico) y pulsa Buscar..."
              {{on "input" this.handleSearchInput}}
            />
            {{#if this.searchText}}
              <button
                type="button"
                id="btn-limpiar-busqueda"
                class="boton-limpiar-busqueda"
                aria-label="Limpiar búsqueda"
                {{on "click" this.clearSearch}}
              >
                ✕ Limpiar
              </button>
            {{/if}}
            <button type="submit" id="btn-buscar" class="boton-buscar">
              🔍 Buscar
            </button>
          </form>
        </div>
      </div>
    </header>
  </template>
}
