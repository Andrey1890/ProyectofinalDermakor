import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';

function isIndexOpen(openSet, idx) {
  return openSet.includes(idx);
}

export default class FaqAccordion extends Component {
  @tracked openIndices = [0];

  toggle = (idx) => {
    if (this.openIndices.includes(idx)) {
      this.openIndices = this.openIndices.filter((i) => i !== idx);
    } else {
      this.openIndices = [...this.openIndices, idx];
    }
  };

  <template>
    <div class="lista-faq">
      {{#each @items as |item idx|}}
        {{#let (isIndexOpen this.openIndices idx) as |isOpen|}}
          <div class="item-faq {{if isOpen 'abierto'}}">
            <button
              type="button"
              class="faq-pregunta"
              aria-expanded={{if isOpen "true" "false"}}
              {{on "click" (fn this.toggle idx)}}
            >
              <span>{{item.pregunta}}</span>
              <span aria-hidden="true">{{if isOpen "−" "+"}}</span>
            </button>
            <div class="faq-respuesta">
              {{item.respuesta}}
            </div>
          </div>
        {{/let}}
      {{/each}}
    </div>
  </template>
}
