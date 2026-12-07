import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';

<template>
  {{pageTitle "DERMAKOR - Página no encontrada"}}
  <div class="contenedor u-s-573c81">
    <div class="carrito-vacio-bloque">
      <h1 class="u-s-90f73b">
        Ruta no encontrada (404)
      </h1>
      <p class="u-s-b0045b">
        La sección que buscas no existe o fue movida dentro de DERMAKOR.
      </p>
      <LinkTo @route="index" class="boton-primario">Volver al inicio</LinkTo>
    </div>
  </div>
</template>
