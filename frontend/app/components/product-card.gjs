import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { LinkTo } from '@ember/routing';
import {
  assetUrl,
  buildWebpSrcset,
  formatMoney,
  miniWebpPath,
} from 'dermakor-ember/utils/dermakor';

export default class ProductCard extends Component {
  @service cart;

  get isPro() {
    return this.args.product?.tipoUso === 'profesional';
  }

  get stock() {
    return Number(this.args.product?.stock ?? 25);
  }

  get isOutOfStock() {
    return this.stock <= 0;
  }

  get miniSrc() {
    return assetUrl(miniWebpPath(this.args.product?.imagen));
  }

  get srcset() {
    return buildWebpSrcset(this.args.product?.imagen);
  }

  addToCart = () => {
    this.cart.addProduct(this.args.product, 1);
  };

  <template>
    <article class="tarjeta-producto">
      {{#if @product.imagen}}
        <div class="tarjeta-producto-imagen">
          <img
            src={{this.miniSrc}}
            srcset={{this.srcset}}
            sizes="(max-width: 600px) 160px, 240px"
            width="400"
            height="300"
            loading={{if @eager "eager" "lazy"}}
            fetchpriority={{if @eager "high" "auto"}}
            decoding="async"
            alt="Envase clínico de {{@product.nombre}} ({{@product.presentacion}})"
          />
        </div>
      {{else}}
        <div class="tarjeta-producto-imagen vacia">
          <div class="placeholder-vacio">
            <span aria-hidden="true">📷</span>
            <small>Fotografía oficial en actualización</small>
          </div>
        </div>
      {{/if}}

      <div class="tarjeta-producto-cuerpo">
        <div class="tarjeta-meta">
          <span class="insignia-tipo {{if this.isPro 'profesional' 'casa'}}">
            {{if this.isPro "Profesional" "Uso en casa"}}
          </span>
          <span class="u-s-234ef6">{{@product.marca}}</span>
        </div>

        <h3 class="tarjeta-producto-titulo">{{@product.nombre}}</h3>
        <div class="tarjeta-producto-presentacion">{{@product.presentacion}}</div>
        <div class="tarjeta-producto-precio">
          {{formatMoney @product.precio}}
          <span>{{if this.isPro "Profesional" "PVP"}}</span>
        </div>

        {{#if this.isOutOfStock}}
          <div class="u-s-9cc696">
            ⚠️ Agotado
          </div>
          <button
            type="button"
            class="boton-comprar-tarjeta u-s-23749a"
            disabled
            aria-label="Agotado: {{@product.nombre}}"
          >
            Agotado
          </button>
        {{else}}
          <div class="u-s-45a240">
            ✓ {{this.stock}} disponibles
          </div>
          <button
            type="button"
            class="boton-comprar-tarjeta"
            aria-label="Añadir al carrito: {{@product.nombre}}"
            {{on "click" this.addToCart}}
          >
            Añadir al carrito
          </button>
        {{/if}}

        <LinkTo
          @route="producto"
          @model={{@product.id}}
          class="boton-ver-tarjeta u-s-fc824a"
          aria-label="Ver detalle de {{@product.nombre}}"
        >
          Ver detalle
        </LinkTo>
      </div>
    </article>
  </template>
}
