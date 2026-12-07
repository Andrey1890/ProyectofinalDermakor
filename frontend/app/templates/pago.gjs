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

    <form class="layout-checkout-grid" novalidate {{on "submit" @controller.submitPayment}}>
      <div class="caja-formulario">
        <h2 class="titulo-seccion-form">Tarjeta de Crédito o Débito</h2>
        <p class="u-s-1bdda8">
          Tus datos de tarjeta se validan con máscara numérica estricta en memoria y nunca se almacenan
          en el navegador ni en la base de datos.
        </p>

        <div class="campo-grupo">
          <label class="campo-etiqueta" for="pg-titular">Titular de la tarjeta *</label>
          <input
            id="pg-titular"
            type="text"
            class="campo-control {{if @controller.fieldErrors.titular 'campo-invalido'}}"
            autocomplete="cc-name"
            placeholder="MARIA FERNANDEZ"
            value={{@controller.titular}}
            aria-invalid={{if @controller.fieldErrors.titular "true" "false"}}
            aria-describedby={{if @controller.fieldErrors.titular "pg-err-titular"}}
            required
            {{on "input" (fn @controller.updateField "titular")}}
          />
          {{#if @controller.fieldErrors.titular}}
            <span id="pg-err-titular" class="campo-error-inline" role="alert">
              {{@controller.fieldErrors.titular}}
            </span>
          {{/if}}
        </div>

        <div class="campo-grupo">
          <div class="campo-label-row">
            <label class="campo-etiqueta" for="pg-num">Número de tarjeta (solo dígitos) *</label>
            {{#if @controller.cardBrand}}
              <span class="badge-tarjeta-marca">{{@controller.cardBrand}}</span>
            {{/if}}
          </div>
          <input
            id="pg-num"
            type="text"
            class="campo-control {{if @controller.fieldErrors.numeroTarjeta 'campo-invalido'}}"
            autocomplete="cc-number"
            inputmode="numeric"
            pattern="[0-9 ]*"
            maxlength="19"
            placeholder="4532 1488 0343 6467"
            value={{@controller.numeroTarjeta}}
            aria-invalid={{if @controller.fieldErrors.numeroTarjeta "true" "false"}}
            aria-describedby={{if @controller.fieldErrors.numeroTarjeta "pg-err-num"}}
            required
            {{on "keydown" @controller.handleNumericKeydown}}
            {{on "input" (fn @controller.updateField "numeroTarjeta")}}
          />
          {{#if @controller.fieldErrors.numeroTarjeta}}
            <span id="pg-err-num" class="campo-error-inline" role="alert">
              {{@controller.fieldErrors.numeroTarjeta}}
            </span>
          {{/if}}
        </div>

        <div class="fila-formulario">
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="pg-exp">Fecha caducidad (MM/AA) *</label>
            <input
              id="pg-exp"
              type="text"
              class="campo-control {{if @controller.fieldErrors.expiracion 'campo-invalido'}}"
              autocomplete="cc-exp"
              inputmode="numeric"
              pattern="[0-9/]*"
              maxlength="5"
              placeholder="12/28"
              value={{@controller.expiracion}}
              aria-invalid={{if @controller.fieldErrors.expiracion "true" "false"}}
              aria-describedby={{if @controller.fieldErrors.expiracion "pg-err-exp"}}
              required
              {{on "keydown" @controller.handleNumericKeydown}}
              {{on "input" (fn @controller.updateField "expiracion")}}
            />
            {{#if @controller.fieldErrors.expiracion}}
              <span id="pg-err-exp" class="campo-error-inline" role="alert">
                {{@controller.fieldErrors.expiracion}}
              </span>
            {{/if}}
          </div>
          <div class="campo-grupo">
            <label class="campo-etiqueta" for="pg-cvv">Código de seguridad (CVV) *</label>
            <input
              id="pg-cvv"
              type="password"
              class="campo-control {{if @controller.fieldErrors.cvv 'campo-invalido'}}"
              autocomplete="cc-csc"
              inputmode="numeric"
              pattern="[0-9]*"
              maxlength="4"
              placeholder="123"
              value={{@controller.cvv}}
              aria-describedby={{if @controller.fieldErrors.cvv "pg-err-cvv"}}
              required
              {{on "keydown" @controller.handleNumericKeydown}}
              {{on "input" (fn @controller.updateField "cvv")}}
            />
            {{#if @controller.fieldErrors.cvv}}
              <span id="pg-err-cvv" class="campo-error-inline" role="alert">
                {{@controller.fieldErrors.cvv}}
              </span>
            {{/if}}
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
