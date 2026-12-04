import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { formatMoney } from 'dermakor-ember/utils/dermakor';

function isEq(a, b) {
  return a === b;
}

<template>
  {{pageTitle "DERMAKOR - Facturación y Envío"}}

  <div class="contenedor u-s-3bc429">
    <span class="u-s-1225d0">
      <LinkTo class="u-s-78d769" @route="carrito">Carrito</LinkTo> &gt; Datos de
      Facturación y Envío
    </span>
    <h1 class="u-s-df7b00">
      Datos del Cliente para Facturación
    </h1>

    {{#if @controller.errorMsg}}
      <div class="admin-alert-err" role="alert">{{@controller.errorMsg}}</div>
    {{/if}}

    <form class="layout-checkout-grid" {{on "submit" @controller.submitBilling}}>
      <div class="caja-formulario">
        <h2 class="titulo-seccion-form">1. Identificación del Cliente (Facturación)</h2>
        <div class="fila-formulario">
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-nombre">Nombre / Razón Social *</label>
            <input
              id="co-nombre"
              type="text"
              class="campo-control"
              value={{@controller.nombre}}
              required
              {{on "input" (fn @controller.updateField "nombre")}}
            />
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-ci">C.I. o R.U.C. *</label>
            <input
              id="co-ci"
              type="text"
              class="campo-control"
              value={{@controller.cedulaRuc}}
              maxlength="13"
              required
              {{on "input" (fn @controller.updateField "cedulaRuc")}}
            />
          </div>
        </div>

        <div class="fila-formulario">
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-correo">Correo electrónico *</label>
            <input
              id="co-correo"
              type="email"
              class="campo-control"
              value={{@controller.correo}}
              required
              {{on "input" (fn @controller.updateField "correo")}}
            />
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-tel">Teléfono *</label>
            <input
              id="co-tel"
              type="tel"
              class="campo-control"
              value={{@controller.telefono}}
              maxlength="10"
              required
              {{on "input" (fn @controller.updateField "telefono")}}
            />
          </div>
        </div>

        <h2 class="titulo-seccion-form u-s-194b57">
          2. Dirección de Entrega en Ecuador
        </h2>
        <div class="campo-grupo">
          <label class="campo-etiqueta" for="co-dir">Dirección completa *</label>
          <input
            id="co-dir"
            type="text"
            class="campo-control"
            value={{@controller.direccion}}
            required
            {{on "input" (fn @controller.updateField "direccion")}}
          />
        </div>

        <div class="fila-formulario tres">
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-ciudad">Ciudad *</label>
            <input
              id="co-ciudad"
              type="text"
              class="campo-control"
              value={{@controller.ciudad}}
              required
              {{on "input" (fn @controller.updateField "ciudad")}}
            />
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-prov">Provincia *</label>
            <input
              id="co-prov"
              type="text"
              class="campo-control"
              value={{@controller.provincia}}
              required
              {{on "input" (fn @controller.updateField "provincia")}}
            />
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="co-cp">Cód. Postal</label>
            <input
              id="co-cp"
              type="text"
              class="campo-control"
              value={{@controller.codigoPostal}}
              {{on "input" (fn @controller.updateField "codigoPostal")}}
            />
          </div>
        </div>

        <h2 class="titulo-seccion-form u-s-194b57">
          3. Método de Envío Cotizado
        </h2>
        {{#each @controller.shippingOptions as |opt|}}
          <label
            class="tarjeta-opcion-envio-radio {{if (isEq @controller.cart.shippingId opt.id) 'seleccionada'}}"
          >
            <span class="u-s-89087e">
              <input
                type="radio"
                name="metodo-envio"
                value={{opt.id}}
                checked={{isEq @controller.cart.shippingId opt.id}}
                {{on "change" (fn @controller.selectShippingOption opt.id)}}
              />
              <span>
                <strong class="u-s-0adff4">{{opt.nombre}}</strong>
                <span class="u-s-ae5bb5">{{opt.descripcion}}</span>
              </span>
            </span>
            <strong class="u-s-d7ebd2">{{formatMoney opt.costo}}</strong>
          </label>
        {{/each}}
      </div>

      <aside class="tarjeta-resumen">
        <h2 class="resumen-titulo">Resumen Seguro de Compra</h2>
        <div class="linea-resumen">
          <span>Subtotal</span>
          <span>{{formatMoney @controller.cart.subtotal}}</span>
        </div>
        {{#if @controller.cart.discountAmount}}
          <div class="linea-resumen u-s-1099c2">
            <span>Descuento</span>
            <span>-{{formatMoney @controller.cart.discountAmount}}</span>
          </div>
        {{/if}}
        <div class="linea-resumen">
          <span>IVA (15%)</span>
          <span>{{formatMoney @controller.cart.iva}}</span>
        </div>
        <div class="linea-resumen">
          <span>Envío</span>
          <span>{{formatMoney @controller.cart.shippingCost}}</span>
        </div>
        <div class="linea-resumen total">
          <span>Total</span>
          <span>{{formatMoney @controller.cart.total}}</span>
        </div>
        <button type="submit" class="boton-primario u-s-8588e4">
          Continuar al Pago →
        </button>
      </aside>
    </form>
  </div>
</template>
