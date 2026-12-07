import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import CatalogExplorer from 'dermakor-ember/components/catalog-explorer';

<template>
  {{pageTitle "DERMAKOR - Uso en Casa | Línea Dermclar 2026"}}

  <div class="contenedor">
    <div class="u-s-bc86f8">
      <span class="u-s-1225d0">
        <LinkTo class="u-s-78d769" @route="index">Inicio</LinkTo> &gt; Uso en Casa
      </span>
      <h1 class="u-s-a162a5">
        Rutina Experta de Uso en Casa
      </h1>
      <p class="u-s-10bf69">
        Productos dermatológicos seguros para tu cuidado diario con respaldo clínico
        Dermclar.
      </p>
    </div>

    <CatalogExplorer
      @products={{@controller.catalog.products}}
      @isLoading={{@controller.catalog.isLoading}}
      @fixedUso="casa"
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
