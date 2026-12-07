import Component from '@glimmer/component';
import { service } from '@ember/service';
import { on } from '@ember/modifier';

export default class ToastNotification extends Component {
  @service toast;

  <template>
    {{#if this.toast.isVisible}}
      <div
        id="toast-notificacion"
        class="toast-notificacion visible"
        role="status"
        aria-live="polite"
      >
        <span>{{this.toast.message}}</span>
        {{#if this.toast.canUndo}}
          <button
            type="button"
            class="toast-btn-deshacer"
            {{on "click" this.toast.undo}}
          >
            Deshacer
          </button>
        {{/if}}
        <button class="u-s-605751"
          type="button"
          aria-label="Cerrar aviso"
          {{on "click" this.toast.hide}}
        >
          ×
        </button>
      </div>
    {{/if}}
  </template>
}
