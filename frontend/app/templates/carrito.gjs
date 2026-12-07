import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { assetUrl, formatMoney, miniWebpPath } from 'dermakor-ember/utils/dermakor';

function lineTotal(item) {
  return formatMoney(Number(item.precio || 0) * Number(item.cantidad || 0));
}

function itemMini(item) {
  return assetUrl(miniWebpPath(item?.imagen || 'images/01_exoface.webp'));
}

<template>
  {{pageTitle "DERMAKOR - Tu Carrito de Compras"}}

  <div class="contenedor u-s-3bc429">
    <div class="u-s-004a1a">
      <div>
        <span class="u-s-1225d0">
          <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt; Carrito de Compras
        </span>
        <h1 class="u-s-d4f6f8">
          Tu carrito
        </h1>
      </div>
      <span class="u-s-d9626e">
        {{@controller.cart.totalItems}} artículo(s) seleccionados
      </span>
    </div>

    {{#if @controller.cart.isEmpty}}
      <div id="carrito-vacio-aviso" class="carrito-vacio-bloque">
        <div class="u-s-636077" aria-hidden="true">🛍️</div>
        <h2 class="u-s-ef04f2">
          Tu carrito está vacío
        </h2>
        <p class="u-s-88ae54">
          Explora nuestras fórmulas Dermclar y Medical Skin para armar tu rutina.
        </p>
        <LinkTo @route="catalogo" class="boton-primario">Explorar catálogo →</LinkTo>
      </div>
    {{else}}
      <div class="layout-carrito">
        <div class="lista-items-carrito">
          {{#each @controller.cart.items as |item|}}
            <div class="item-carrito">
              <img
                src={{itemMini item}}
                class="item-carrito-img"
                width="70"
                height="70"
                alt="Envase de {{item.nombre}}"
              />
              <div class="item-carrito-detalles">
                <h3>{{item.nombre}}</h3>
                <p>{{item.presentacion}} • {{item.marca}}</p>
                <button
                  type="button"
                  class="boton-eliminar-item"
                  {{on "click" (fn @controller.cart.removeItem item.id)}}
                >
                  Eliminar
                </button>
              </div>
              <div class="control-cantidad">
                <button
                  type="button"
                  class="btn-qty"
                  aria-label="Reducir cantidad de {{item.nombre}}"
                  {{on "click" (fn @controller.cart.updateQuantity item.id -1)}}
                >
                  -
                </button>
                <div class="valor-qty">{{item.cantidad}}</div>
                <button
                  type="button"
                  class="btn-qty"
                  aria-label="Aumentar cantidad de {{item.nombre}}"
                  {{on "click" (fn @controller.cart.updateQuantity item.id 1)}}
                >
                  +
                </button>
              </div>
              <div class="item-carrito-precio">{{lineTotal item}}</div>
            </div>
          {{/each}}
        </div>

        <aside class="tarjeta-resumen" aria-label="Resumen de compra">
          <h2 class="resumen-titulo">Resumen con IVA y Flete</h2>

          <form class="caja-cupon-descuento" {{on "submit" @controller.applyCoupon}}>
            <label for="input-codigo-cupon">¿Tienes un cupón de descuento?</label>
            <div class="fila-cupon-input">
              <input
                id="input-codigo-cupon"
                type="text"
                value={{@controller.couponCode}}
                placeholder="Ej. DERMAKOR10"
                {{on "input" @controller.updateCouponCode}}
              />
              <button type="submit" class="btn-accion-sm">Aplicar</button>
            </div>
            {{#if @controller.couponFeedback}}
              <div
                class="u-mt-6 u-fs-12 u-fw-600 {{if @controller.couponOk 'u-col-green' 'u-col-red'}}"
                role="status"
              >
                {{@controller.couponFeedback}}
              </div>
            {{/if}}
          </form>

          <div class="linea-resumen">
            <span>Subtotal</span>
            <span>{{formatMoney @controller.cart.subtotal}}</span>
          </div>
          {{#if @controller.cart.discountAmount}}
            <div class="linea-resumen u-s-f83684">
              <span>Descuento ({{@controller.cart.cupon.codigo}})</span>
              <span>-{{formatMoney @controller.cart.discountAmount}}</span>
            </div>
          {{/if}}
          <div class="linea-resumen">
            <span>IVA (15%)</span>
            <span>{{formatMoney @controller.cart.iva}}</span>
          </div>
          <div class="linea-resumen">
            <span>Envío ({{@controller.cart.selectedShipping.nombre}})</span>
            <span>{{formatMoney @controller.cart.shippingCost}}</span>
          </div>
          <div class="linea-resumen total">
            <span>Total a pagar</span>
            <span>{{formatMoney @controller.cart.total}}</span>
          </div>

          <button
            type="button"
            class="boton-primario u-s-199b6f"
            {{on "click" @controller.proceedToCheckout}}
          >
            {{if @controller.auth.isAuthenticated "Continuar a Facturación →" "Iniciar Sesión y Facturar →"}}
          </button>
        </aside>
      </div>
    {{/if}}
  </div>
</template>
