import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import CatalogExplorer from 'dermakor-ember/components/catalog-explorer';

<template>
  {{pageTitle "DERMAKOR - Catálogo de Productos | Dermclar & Medical Skin 2026"}}

  <div class="contenedor">
    <div class="u-s-bc86f8">
      <span class="u-s-1225d0">
        <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt; Catálogo de Productos
      </span>
      <h1 class="u-s-a162a5">
        El cuidado que eliges para ti
      </h1>
      <p class="u-s-10bf69">
        Explora las fórmulas Dermclar y Medical Skin. Compara principios activos y
        encuentra la solución ideal.
      </p>
    </div>

    <CatalogExplorer
      @products={{@controller.catalog.products}}
      @isLoading={{@controller.catalog.isLoading}}
      @q={{@controller.q}}
      @cat={{@controller.cat}}
      @uso={{@controller.uso}}
      @marca={{@controller.marca}}
      @min={{@controller.min}}
      @max={{@controller.max}}
      @orden={{@controller.orden}}
      @page={{@controller.page}}
      @onUpdateParams={{@controller.updateParams}}
    />
  </div>
</template>
