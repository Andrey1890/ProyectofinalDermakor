import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import FaqAccordion from 'dermakor-ember/components/faq-accordion';

<template>
  {{pageTitle "DERMAKOR - Centro de Ayuda y Sedes"}}

  <div class="contenedor u-s-3bc429">
    <span class="u-s-1225d0">
      <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt; Centro de Ayuda
    </span>
    <h1 class="u-s-449437">
      Centro de Ayuda y Atención al Cliente
    </h1>

    <section class="seccion-faq u-s-91e2ae">
      <h2 class="titulo-seccion u-s-ccd7dd">Preguntas Frecuentes</h2>
      <p class="u-s-a5e3f6">
        Información sobre facturación electrónica SRI, envíos y fichas técnicas.
      </p>
      <FaqAccordion @items={{@controller.faqs}} />
    </section>

    <section>
      <h2 class="titulo-seccion u-s-d32779">Nuestros Puntos de Distribución</h2>
      <div class="mapa-sitio-grid">
        {{#each @model as |sede|}}
          <div class="tarjeta-mapa-nodo">
            <h3>🏢 {{sede.nombre}}</h3>
            <p class="u-s-8fcd5e">
              {{sede.direccion}}
            </p>
            <div class="u-s-e06d27">
              📍 {{sede.ciudad}} - Ecuador
            </div>
          </div>
        {{/each}}
      </div>
    </section>
  </div>
</template>
