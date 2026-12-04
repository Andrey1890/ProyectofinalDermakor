import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import CatalogExplorer from 'dermakor-ember/components/catalog-explorer';

<template>
  {{pageTitle "DERMAKOR - Selección Profesional | Cabina y Viales 2026"}}

  <div class="contenedor">
    <div class="u-s-bc86f8">
      <span class="u-s-1225d0">
        <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt; Selección Profesional
      </span>
      <h1 class="u-s-a162a5">
        Selección Exclusiva Uso Profesional
      </h1>
      <p class="u-s-10bf69">
        Viales estériles, aparatología e insumos de grado médico para especialistas.
      </p>
    </div>

    <CatalogExplorer
      @products={{@controller.catalog.products}}
      @isLoading={{@controller.catalog.isLoading}}
      @fixedUso="profesional"
      @q={{@controller.q}}
      @cat={{@controller.cat}}
      @marca={{@controller.marca}}
      @min={{@controller.min}}
      @max={{@controller.max}}
      @orden={{@controller.orden}}
      @page={{@controller.page}}
      @onUpdateParams={{@controller.updateParams}}
    />
  </div>
</template>
