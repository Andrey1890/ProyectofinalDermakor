import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import ProductCard from 'dermakor-ember/components/product-card';

<template>
  {{pageTitle (if @model @model.nombre "Producto - DERMAKOR")}}

  <div class="contenedor u-s-3bc429">
    {{#if @model}}
      <div class="u-s-004a1a">
        <span class="u-s-1225d0">
          <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt;
          <LinkTo class="u-s-78d769" @route="catalogo">Catálogo</LinkTo> &gt;
          <strong>{{@model.nombre}}</strong>
        </span>
        <LinkTo @route="catalogo" class="enlace-ver-mas u-s-b84c7d">
          ← Volver al catálogo
        </LinkTo>
      </div>

      <div class="modal-grid-principal u-s-625794">
        <div class="modal-imagen-col u-s-605deb">
          <img class="u-s-2d32af"
            src={{@controller.imageSrc}}
            width="800"
            height="600"
            fetchpriority="high"
            decoding="async"
            alt="Envase clínico de {{@model.nombre}} ({{@model.presentacion}})"
          />
        </div>

        <div class="modal-info-col">
          <div class="u-s-245443">
            <span class="insignia-tipo {{if @controller.isPro 'profesional' 'casa'}}">
              {{if @controller.isPro "Uso profesional" "Uso en casa"}}
            </span>
            <span class="u-s-d03a1e">{{@model.marca}}</span>
            <span class="u-s-a37bd3">
              {{@model.categoria}}
            </span>
          </div>

          <h1 class="u-s-75a0cc">
            {{@model.nombre}}
          </h1>
          <p class="modal-subtitulo">{{@model.subtitulo}}</p>
          <div class="u-s-6ad398">
            {{@model.presentacion}}
          </div>

          <div class="modal-precio">
            {{@controller.formattedPrice}}
            <span class="u-s-771722">
              ({{if @controller.isPro "Precio Profesional" "PVP"}})
            </span>
          </div>

          {{#if @controller.isOutOfStock}}
            <div class="u-s-30373e">
              ⚠️ Agotado temporalmente
            </div>
          {{else}}
            <div class="u-s-c3f002">
              ✓ {{@controller.stock}} unidades disponibles
            </div>
          {{/if}}

          <p class="u-s-d5f4e1">
            {{@model.descripcion}}
          </p>

          <div class="modal-acciones-compra">
            <div class="control-cantidad">
              <button
                type="button"
                class="btn-qty"
                aria-label="Disminuir cantidad"
                {{on "click" (fn @controller.changeQty -1)}}
              >
                -
              </button>
              <div class="valor-qty">{{@controller.qty}}</div>
              <button
                type="button"
                class="btn-qty"
                aria-label="Aumentar cantidad"
                {{on "click" (fn @controller.changeQty 1)}}
              >
                +
              </button>
            </div>
            <button
              type="button"
              class="boton-primario u-s-49cdf8"
              disabled={{@controller.isOutOfStock}}
              {{on "click" @controller.addToCart}}
            >
              {{if @controller.isOutOfStock "Agotado" "Añadir al carrito"}}
            </button>
            <LinkTo @route="carrito" class="boton-secundario">Ir al carrito →</LinkTo>
          </div>
        </div>
      </div>

      <div class="modal-detalles-tecnicos u-s-8a62d8">
        <div class="bloque-detalle-seccion">
          <h2>🧪 Lo que contiene la fórmula (Principios Activos)</h2>
          <ul class="lista-con-vinetas">
            {{#each @model.principiosActivos as |act|}}
              <li>{{act}}</li>
            {{/each}}
          </ul>
        </div>

        <div class="bloque-detalle-seccion">
          <h2>✨ Beneficios Comprobados</h2>
          <ul class="lista-con-vinetas">
            {{#each @model.beneficios as |ben|}}
              <li>{{ben}}</li>
            {{/each}}
          </ul>
        </div>

        <div class="bloque-detalle-seccion">
          <h2>📋 Antes de usarlo / Modo de aplicación</h2>
          <div class="alerta-mensaje alerta-aviso u-s-c42e0e">
            <span>{{@model.modoUso}}</span>
          </div>
        </div>
      </div>

      {{#if @controller.relatedProducts.length}}
        <section class="u-s-bad75b">
          <h2 class="titulo-seccion u-s-96ff27">También puedes explorar</h2>
          <div class="productos-grid">
            {{#each @controller.relatedProducts as |rel|}}
              <ProductCard @product={{rel}} />
            {{/each}}
          </div>
        </section>
      {{/if}}
    {{else}}
      <div class="ficha-skeleton-wrap">
        <div class="skeleton-box u-s-0b6706"></div>
        <div>
          <h1 class="u-s-ee690f">Producto no encontrado</h1>
          <p class="u-s-0ac800">
            No encontramos la fórmula solicitada en el catálogo actual.
          </p>
          <LinkTo @route="catalogo" class="boton-primario">Explorar catálogo completo</LinkTo>
        </div>
      </div>
    {{/if}}
  </div>
</template>
