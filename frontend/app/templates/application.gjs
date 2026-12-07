import { pageTitle } from 'ember-page-title';
import { on } from '@ember/modifier';
import SiteHeader from 'dermakor-ember/components/site-header';
import SiteFooter from 'dermakor-ember/components/site-footer';
import AuthModal from 'dermakor-ember/components/auth-modal';
import ProductQuickModal from 'dermakor-ember/components/product-quick-modal';
import ToastNotification from 'dermakor-ember/components/toast-notification';

function skipToMain(event) {
  event.preventDefault();
  const el = document.getElementById('contenido-principal');
  if (el) {
    el.focus();
    el.scrollIntoView({ behavior: 'smooth' });
  }
}

<template>
  {{pageTitle "DERMAKOR - Tienda Oficial Dermocosmética 2026"}}

  <a
    href="#contenido-principal"
    class="skip-link"
    {{on "click" skipToMain}}
  >
    Saltar al contenido principal
  </a>

  <SiteHeader />

  <main id="contenido-principal" tabindex="-1" class="vista-pagina">
    {{outlet}}
  </main>

  <SiteFooter />
  <AuthModal />
  <ProductQuickModal />
  <ToastNotification />
</template>
