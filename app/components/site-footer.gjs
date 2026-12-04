import Component from '@glimmer/component';
import { LinkTo } from '@ember/routing';

export default class SiteFooter extends Component {
  <template>
    <footer class="pie-de-pagina">
      <div class="contenedor">
        <h2 class="sr-only">Información institucional y navegación de pie de página</h2>
        <div class="footer-grid">
          <div class="footer-marca">
            <h3>DERMAKOR</h3>
            <p>
              Tu tienda y catálogo de dermocosmética médica avanzada. Productos y
              fórmulas exclusivas de <strong>Dermclar</strong> y
              <strong>Medical Skin</strong>.
            </p>
            <div class="u-s-04aac5">
              Distribuidor Autorizado Ecuador: Edificio La Casa, Av. República y
              Atahualpa. Tel: 099-609-6996
            </div>
          </div>

          <div class="footer-columna">
            <h3>Explorar</h3>
            <ul class="footer-enlaces">
              <li><LinkTo @route="uso-en-casa">Uso en casa - Línea Dermclar</LinkTo></li>
              <li>
                <LinkTo @route="catalogo" @query={{this.exosomasQuery}}>
                  Línea Exosomas con Nanotecnología
                </LinkTo>
              </li>
              <li><LinkTo @route="profesional">Selección Profesional y Viales</LinkTo></li>
              <li><LinkTo @route="catalogo">Catálogo General 2026</LinkTo></li>
            </ul>
          </div>

          <div class="footer-columna">
            <h3>Atención al Cliente</h3>
            <ul class="footer-enlaces">
              <li><LinkTo @route="ayuda">Preguntas frecuentes y ayuda</LinkTo></li>
              <li><LinkTo @route="carrito">Ver mi carrito de compras</LinkTo></li>
              <li>
                <a
                  href="https://wa.me/593996096996"
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  Contacto WhatsApp Oficial
                </a>
              </li>
            </ul>
          </div>
        </div>

        <div class="footer-inferior">
          <div>
            Información y precios según catálogo Dermclar &amp; Medical Skin 2026.
            Todos los derechos reservados.
          </div>
          <div>DERMAKOR Ecuador • Plataforma SPA en Ember.js + API Vercel</div>
        </div>
      </div>
    </footer>
  </template>

  exosomasQuery = { cat: 'Exosomas', page: 1 };
}
