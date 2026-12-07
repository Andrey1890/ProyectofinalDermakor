import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { LinkTo } from '@ember/routing';
import trapFocus from 'dermakor-ember/modifiers/trap-focus';
import { assetUrl, formatMoney } from 'dermakor-ember/utils/dermakor';

function isPro(tipo) {
  return tipo === 'profesional';
}

function getStock(p) {
  return Number(p?.stock ?? 25);
}

function isOutOfStock(p) {
  return getStock(p) <= 0;
}

export default class ProductQuickModal extends Component {
  @service modal;
  @service cart;

  closeModal = () => {
    this.modal.close();
  };

  addFromModal = () => {
    if (!this.modal.product) return;
    const added = this.cart.addProduct(this.modal.product, this.modal.qty);
    if (added) {
      this.modal.close();
    }
  };

  openRelated = (prod) => {
    this.modal.openProduct(prod);
  };

  <template>
    {{#if this.modal.isOpen}}
      {{#let this.modal.product as |prod|}}
        <div
          id="modal-detalle-producto"
          class="modal-overlay abierto"
          role="dialog"
          aria-modal="true"
          aria-labelledby="modal-titulo"
          {{trapFocus onClose=this.closeModal}}
        >
          <div class="modal-contenedor">
            <button
              type="button"
              class="modal-cerrar-btn"
              aria-label="Cerrar ventana"
              {{on "click" this.closeModal}}
            >
              ×
            </button>

            <div class="modal-grid-principal">
              <div class="modal-imagen-col">
                <img
                  src={{assetUrl prod.imagen}}
                  width="800"
                  height="600"
                  decoding="async"
                  alt="Vista detallada de {{prod.nombre}} ({{prod.presentacion}})"
                />
              </div>

              <div class="modal-info-col">
                <div class="u-s-6b56e7">
                  <span class="insignia-tipo {{if (isPro prod.tipoUso) 'profesional' 'casa'}}">
                    {{if (isPro prod.tipoUso) "Uso profesional" "Uso en casa"}}
                  </span>
                  <span class="u-s-d03a1e">{{prod.marca}}</span>
                </div>

                <h2 id="modal-titulo">{{prod.nombre}}</h2>
                <p class="modal-subtitulo">{{prod.subtitulo}}</p>
                <div class="u-s-6ad398">
                  {{prod.presentacion}}
                </div>
                <div class="modal-precio">
                  {{formatMoney prod.precio}}
                  <span class="u-s-813318">
                    {{if (isPro prod.tipoUso) "Profesional" "PVP"}}
                  </span>
                </div>
                <p class="u-s-febd78">
                  {{prod.descripcion}}
                </p>

                <div class="modal-acciones-compra">
                  <div class="control-cantidad">
                    <button
                      type="button"
                      class="btn-qty"
                      aria-label="Disminuir cantidad"
                      {{on "click" (fn this.modal.changeQty -1)}}
                    >
                      -
                    </button>
                    <div class="valor-qty">{{this.modal.qty}}</div>
                    <button
                      type="button"
                      class="btn-qty"
                      aria-label="Aumentar cantidad"
                      {{on "click" (fn this.modal.changeQty 1)}}
                    >
                      +
                    </button>
                  </div>
                  <button
                    type="button"
                    class="boton-primario u-s-49cdf8"
                    disabled={{isOutOfStock prod}}
                    {{on "click" this.addFromModal}}
                  >
                    {{if (isOutOfStock prod) "Agotado" "Añadir al carrito"}}
                  </button>
                </div>

                <div class="u-s-65c1c0">
                  <LinkTo
                    @route="producto"
                    @model={{prod.id}}
                    class="enlace-ver-mas u-s-766745"
                    {{on "click" this.closeModal}}
                  >
                    Ver ficha completa del producto →
                  </LinkTo>
                </div>
              </div>
            </div>

            <div class="modal-detalles-tecnicos">
              <div class="bloque-detalle-seccion">
                <h3>🧪 Lo que contiene la fórmula (Principios Activos)</h3>
                <ul class="lista-con-vinetas">
                  {{#each prod.principiosActivos as |act|}}
                    <li>{{act}}</li>
                  {{/each}}
                </ul>
              </div>

              <div class="bloque-detalle-seccion">
                <h3>✨ Beneficios Comprobados</h3>
                <ul class="lista-con-vinetas">
                  {{#each prod.beneficios as |ben|}}
                    <li>{{ben}}</li>
                  {{/each}}
                </ul>
              </div>

              <div class="bloque-detalle-seccion">
                <h3>📋 Antes de usarlo / Modo de aplicación</h3>
                <div class="alerta-mensaje alerta-aviso u-s-c42e0e">
                  <span>{{prod.modoUso}}</span>
                </div>
              </div>

              {{#if this.modal.relatedProducts.length}}
                <div class="u-s-857103">
                  <h3 class="u-s-d32779">También puedes explorar</h3>
                  <div class="productos-grid u-s-3d7b39">
                    {{#each this.modal.relatedProducts as |rel|}}
                      <div class="tarjeta-producto u-s-b59e45">
                        <h4 class="u-s-1e4889">
                          {{rel.nombre}}
                        </h4>
                        <div class="u-s-de9d7b">
                          {{formatMoney rel.precio}}
                        </div>
                        <button
                          type="button"
                          class="btn-accion-sm"
                          {{on "click" (fn this.openRelated rel)}}
                        >
                          Ver producto
                        </button>
                      </div>
                    {{/each}}
                  </div>
                </div>
              {{/if}}
            </div>
          </div>
        </div>
      {{/let}}
    {{/if}}
  </template>
}
