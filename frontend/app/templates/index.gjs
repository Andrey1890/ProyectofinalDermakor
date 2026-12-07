import { pageTitle } from 'ember-page-title';
import { LinkTo } from '@ember/routing';
import ProductCard from 'dermakor-ember/components/product-card';
import FaqAccordion from 'dermakor-ember/components/faq-accordion';
import {
  assetUrl,
  formatMoney,
  miniWebpPath,
} from 'dermakor-ember/utils/dermakor';

function catQuery(cat) {
  return { cat, page: 1 };
}

function imgMini(p) {
  return assetUrl(miniWebpPath(p?.imagen));
}

<template>
  {{pageTitle "DERMAKOR - Cuidado experto. Tu propia rutina | Dermclar 2026"}}

  <section class="hero-seccion">
    <div class="contenedor">
      <div class="hero-grid">
        <div>
          <div class="etiqueta-hero">DERMOCOSMÉTICA • SELECCIÓN DERMCLAR 2026</div>
          <h1 class="titulo-hero">Cuidado experto.<br />Tu propia rutina.</h1>
          <p class="descripcion-hero">
            Encuentra productos para cuidar tu piel en casa y una selección diferenciada
            con alta tecnología científica para profesionales.
          </p>
          <div class="hero-botones">
            <LinkTo @route="uso-en-casa" class="boton-primario">
              Explorar uso en casa
            </LinkTo>
            <LinkTo
              @route="catalogo"
              @query={{catQuery "Exosomas"}}
              class="boton-secundario"
            >
              Ver línea Exosomas
            </LinkTo>
          </div>
        </div>

        <div class="hero-imagen-box">
          <img class="u-s-1ebc34"
            src={{@controller.heroMainSrc}}
            srcset={{@controller.heroSrcset}}
            sizes="(max-width: 992px) 92vw, 480px"
            width="960"
            height="720"
            fetchpriority="high"
            decoding="async"
            alt="Colección clínica de cuidado facial DERMAKOR: sérum revitalizante y ampollas Dermclar"
          />
        </div>
      </div>
    </div>
  </section>

  <section class="seccion-espaciada">
    <div class="contenedor">
      <h2 class="titulo-seccion">Encuentra tu cuidado</h2>
      <div class="categorias-grid">
        {{#each @controller.quickCategories as |c|}}
          <LinkTo
            @route="catalogo"
            @query={{catQuery c.cat}}
            class="tarjeta-categoria-rapida"
          >
            <div class="categoria-sup">{{c.sup}}</div>
            <div class="categoria-nom">{{c.nom}}</div>
            <div class="categoria-cta">Explorar →</div>
          </LinkTo>
        {{/each}}
      </div>
    </div>
  </section>

  <section class="seccion-espaciada u-s-f05c9a">
    <div class="contenedor">
      <div class="u-s-e0adb5">
        <h2 class="titulo-seccion u-s-a2d48c">Tu rutina empieza aquí</h2>
        <LinkTo @route="uso-en-casa" class="enlace-ver-mas">
          Ver todos los de uso en casa →
        </LinkTo>
      </div>

      <div class="productos-grid">
        {{#each @controller.featuredHome as |prod|}}
          <ProductCard @product={{prod}} @eager={{true}} />
        {{/each}}
      </div>
    </div>
  </section>

  {{#if @controller.exosomasList.length}}
    <section class="seccion-espaciada">
      <div class="contenedor">
        <div class="banner-exosomas-bloque u-s-9d7c0e">
          <div class="banner-exosomas-grid">
            <div class="banner-exosomas-info">
              <div class="tag-exosomas">NANOTECNOLOGÍA CELULAR DERMCLAR</div>
              <h2>Explora la línea Exosomas</h2>
              <p>
                Bioestimulación de última generación con exosomas vegetales, péptidos y
                ácido hialurónico reticulado para resultados clínicos comprobados.
              </p>
              <LinkTo
                @route="catalogo"
                @query={{catQuery "Exosomas"}}
                class="boton-primario"
              >
                Descubrir Exosomas →
              </LinkTo>
            </div>

            <div class="exosomas-mini-grid">
              {{#each @controller.exosomasList as |exo|}}
                <LinkTo
                  @route="producto"
                  @model={{exo.id}}
                  class="tarjeta-exosoma-mini u-s-b8876c"
                >
                  <img
                    src={{imgMini exo}}
                    width="400"
                    height="300"
                    loading="lazy"
                    decoding="async"
                    alt="Envase clínico de {{exo.nombre}} ({{exo.presentacion}})"
                  />
                  <h3 class="u-s-c3b0bd">
                    {{exo.nombre}}
                  </h3>
                  <p>{{exo.presentacion}}</p>
                  <div class="precio-mini">PVP {{formatMoney exo.precio}}</div>
                </LinkTo>
              {{/each}}
            </div>
          </div>
        </div>
      </div>
    </section>
  {{/if}}

  {{#if @controller.proTeasers.length}}
    <section class="seccion-espaciada">
      <div class="contenedor">
        <div class="seccion-profesional-teaser u-s-a2d48c">
          <div class="u-s-41cd66">
            <div>
              <h2 class="titulo-seccion u-s-29cb11">
                Una selección para los más exigentes
              </h2>
              <p class="u-s-a5e3f6">
                Viales estériles, aparatología y formulaciones de cabina médica.
              </p>
            </div>
            <LinkTo @route="profesional" class="boton-secundario">
              Explorar catálogo profesional →
            </LinkTo>
          </div>

          <div class="pro-teaser-grid">
            {{#each @controller.proTeasers as |pro|}}
              <div class="tarjeta-pro-teaser">
                <img
                  src={{imgMini pro}}
                  width="90"
                  height="90"
                  loading="lazy"
                  decoding="async"
                  alt="Envase clínico profesional {{pro.nombre}}"
                />
                <div class="tarjeta-pro-info">
                  <h3>{{pro.nombre}}</h3>
                  <p>{{pro.presentacion}} • {{pro.subtitulo}}</p>
                  <LinkTo
                    @route="producto"
                    @model={{pro.id}}
                    class="enlace-ver-mas u-s-b84c7d"
                  >
                    Ver detalle ({{formatMoney pro.precio}}) →
                  </LinkTo>
                </div>
              </div>
            {{/each}}
          </div>
        </div>
      </div>
    </section>
  {{/if}}

  <section class="seccion-espaciada">
    <div class="contenedor">
      <h2 class="titulo-seccion">Elige con más claridad</h2>
      <div class="pasos-claridad-grid">
        <div class="tarjeta-paso">
          <div class="paso-numero">01</div>
          <h3 class="paso-titulo">Identifica tu objetivo</h3>
          <p class="paso-desc">
            Filtra por uso en casa o cabina profesional y compara principios activos
            reales.
          </p>
        </div>
        <div class="tarjeta-paso">
          <div class="paso-numero">02</div>
          <h3 class="paso-titulo">Verifica lote y stock</h3>
          <p class="paso-desc">
            Consulta disponibilidad en tiempo real respaldada por nuestro control
            FEFO en PostgreSQL.
          </p>
        </div>
        <div class="tarjeta-paso">
          <div class="paso-numero">03</div>
          <h3 class="paso-titulo">Recibe con factura SRI</h3>
          <p class="paso-desc">
            Paga con tarjeta en checkout protegido JWT y obtén tu guía Servientrega y
            comprobante electrónico.
          </p>
        </div>
      </div>

      <div class="seccion-faq u-s-a2d48c">
        <h2 class="titulo-seccion u-s-b30e2c">Antes de comprar</h2>
        <p class="u-s-a5e3f6">
          Resolvemos las dudas más frecuentes sobre tu compra en DERMAKOR.
        </p>
        <FaqAccordion @items={{@controller.faqs}} />
      </div>
    </div>
  </section>
</template>
