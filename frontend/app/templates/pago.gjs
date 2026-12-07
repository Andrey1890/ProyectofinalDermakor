import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { formatMoney } from 'dermakor-ember/utils/dermakor';

<template>
  {{pageTitle "DERMAKOR - Pago Seguro con Tarjeta"}}

  <div class="contenedor u-s-3bc429">
    <span class="u-s-1225d0">
      <LinkTo class="u-s-78d769" @route="checkout">Facturación</LinkTo> &gt; Pago Seguro
    </span>
    <h1 class="u-s-df7b00">
      Método de Pago con Tarjeta
    </h1>

    {{#if @controller.errorMsg}}
      <div class="admin-alert-err" role="alert" aria-live="assertive">
        {{@controller.errorMsg}}
      </div>
    {{/if}}

    <form class="layout-checkout-grid" {{on "submit" @controller.submitPayment}}>
      <div class="caja-formulario">
        <h2 class="titulo-seccion-form">Tarjeta de Crédito o Débito</h2>
        <p class="u-s-1bdda8">
          Tus datos de tarjeta se validan únicamente en memoria y nunca se almacenan
          en el navegador ni en la base de datos.
        </p>

        <div class="campo-grupo">
          <label class="campo-etiqueta" for="pg-titular">Titular de la tarjeta *</label>
          <input
            id="pg-titular"
            type="text"
            class="campo-control"
            autocomplete="cc-name"
            placeholder="MARIA FERNANDEZ"
            value={{@controller.titular}}
            required
            {{on "input" (fn @controller.updateField "titular")}}
          />
        </div>

        <div class="campo-grupo">
          <label class="campo-etiqueta" for="pg-num">Número de tarjeta *</label>
          <input
            id="pg-num"
            type="text"
            class="campo-control"
            autocomplete="cc-number"
            inputmode="numeric"
            maxlength="19"
            placeholder="4532 1488 0343 6467"
            value={{@controller.numeroTarjeta}}
            required
            {{on "input" (fn @controller.updateField "numeroTarjeta")}}
          />
        </div>

        <div class="fila-formulario">
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="pg-exp">Fecha caducidad (MM/AA) *</label>
            <input
              id="pg-exp"
              type="text"
              class="campo-control"
              autocomplete="cc-exp"
              maxlength="5"
              placeholder="12/28"
              value={{@controller.expiracion}}
              required
              {{on "input" (fn @controller.updateField "expiracion")}}
            />
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="pg-cvv">Código de seguridad (CVV) *</label>
            <input
              id="pg-cvv"
              type="password"
              class="campo-control"
              autocomplete="cc-csc"
              inputmode="numeric"
              maxlength="4"
              placeholder="123"
              value={{@controller.cvv}}
              required
              {{on "input" (fn @controller.updateField "cvv")}}
            />
          </div>
        </div>
      </div>

      <aside class="tarjeta-resumen">
        <h2 class="resumen-titulo">Verificación Final</h2>
        <div class="linea-resumen">
          <span>Subtotal</span>
          <span>{{formatMoney @controller.cart.subtotal}}</span>
        </div>
        {{#if @controller.cart.discountAmount}}
          <div class="linea-resumen u-s-1099c2">
            <span>Descuento ({{@controller.cart.cupon.codigo}})</span>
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
          <span>Total a Pagar</span>
          <span>{{formatMoney @controller.cart.total}}</span>
        </div>
        <button
          type="submit"
          class="boton-primario u-s-8588e4"
          disabled={{@controller.isProcessing}}
        >
          {{if @controller.isProcessing "Procesando en servidor..." "Confirmar y Pagar Factura"}}
        </button>
      </aside>
    </form>
  </div>
</template>
