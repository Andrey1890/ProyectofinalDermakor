import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { formatMoney } from 'dermakor-ember/utils/dermakor';

function lineSub(item) {
  return formatMoney(Number(item.precio || 0) * Number(item.cantidad || 0));
}

<template>
  {{pageTitle "DERMAKOR - Factura Electrónica SRI"}}

  <div class="contenedor u-s-3bc429">
    {{#if @controller.cart.lastInvoice}}
      {{#let @controller.cart.lastInvoice as |inv|}}
        <div class="alerta-mensaje alerta-exito u-s-7002f9">
          <h1 class="u-s-0f13f0">
            ✅ Pago Aprobado y Transacción Exitosa ({{inv.pedNumero}})
          </h1>
        </div>

        <div class="caja-formulario">
          <div class="factura-cabecera">
            <div>
              <h2 class="u-s-cc54f1">DERMAKOR ECUADOR</h2>
              <p class="u-s-8559e8">
                R.U.C.: 1792464939001 • Av. República E1-136 y Atahualpa, Quito
              </p>
            </div>
            <div class="factura-numero-caja">
              <h3 class="u-s-2be2ca">FACTURA ELECTRÓNICA</h3>
              <strong>{{inv.facNumero}}</strong>
              <div class="u-s-13954c">{{inv.fecha}}</div>
            </div>
          </div>

          <div class="factura-datos-grid u-s-e4fead">
            <div class="factura-datos-col">
              <h3>Datos de Facturación del Cliente</h3>
              <p><strong>Cliente:</strong> {{inv.cliente.nombre}}</p>
              <p><strong>C.I. / R.U.C.:</strong> {{inv.cliente.cedulaRuc}}</p>
              <p><strong>Correo:</strong> {{inv.cliente.correo}}</p>
            </div>
            <div class="factura-datos-col">
              <h3>Información de Logística y Entrega</h3>
              <p><strong>Método:</strong> {{inv.envio.nombre}}</p>
              <p><strong>Guía:</strong> {{inv.guiaTracking}}</p>
              {{#if inv.autorizacionSri}}
                <p class="u-s-49a359">
                  <strong>Autorización SRI:</strong> {{inv.autorizacionSri}}
                </p>
              {{/if}}
            </div>
          </div>

          <div class="tabla-admin-wrap">
            <table class="tabla-admin">
              <thead>
                <tr>
                  <th>Producto</th>
                  <th>Cant.</th>
                  <th>P. Unitario</th>
                  <th>Total</th>
                </tr>
              </thead>
              <tbody>
                {{#each inv.items as |item|}}
                  <tr>
                    <td>{{item.nombre}} ({{item.presentacion}})</td>
                    <td>{{item.cantidad}}</td>
                    <td>{{formatMoney item.precio}}</td>
                    <td>{{lineSub item}}</td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>

          <div class="u-s-b91a8b">
            <div>Subtotal: <strong>{{formatMoney inv.subtotal}}</strong></div>
            <div>Descuento: <strong>-{{formatMoney inv.descuento}}</strong></div>
            <div>IVA (15%): <strong>{{formatMoney inv.iva}}</strong></div>
            <div>Envío: <strong>{{formatMoney inv.flete}}</strong></div>
            <div class="u-s-23f77c">
              Total Facturado: <strong>{{formatMoney inv.total}}</strong>
            </div>
          </div>

          <div class="u-s-e927e4">
            <button
              type="button"
              class="boton-primario"
              {{on "click" @controller.printInvoice}}
            >
              🖨️ Imprimir Comprobante
            </button>
            <LinkTo @route="catalogo" class="boton-secundario">
              Seguir comprando →
            </LinkTo>
          </div>
        </div>
      {{/let}}
    {{else}}
      <div class="carrito-vacio-bloque">
        <h1 class="u-s-2fe3db">
          Aún no hay una factura reciente en esta sesión
        </h1>
        <p class="u-s-b0045b">
          Puedes consultar tus pedidos anteriores desde tu cuenta.
        </p>
        <LinkTo @route="admin" class="boton-primario">Ver Mis Pedidos</LinkTo>
      </div>
    {{/if}}
  </div>
</template>
