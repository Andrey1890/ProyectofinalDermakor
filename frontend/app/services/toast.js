import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class ToastService extends Service {
  @tracked isVisible = false;
  @tracked message = '';
  @tracked canUndo = false;

  _undoCallback = null;
  _timerId = null;

  show(message, undoCallback = null) {
    this.message = message;
    this._undoCallback = typeof undoCallback === 'function' ? undoCallback : null;
    this.canUndo = Boolean(this._undoCallback);
    this.isVisible = true;

    if (this._timerId) {
      window.clearTimeout(this._timerId);
    }
    this._timerId = window.setTimeout(() => {
      this.hide();
    }, 4500);
  }

  undo = () => {
    if (this._undoCallback) {
      this._undoCallback();
    }
    this.hide();
  };

  hide = () => {
    this.isVisible = false;
    this._undoCallback = null;
    this.canUndo = false;
    if (this._timerId) {
      window.clearTimeout(this._timerId);
      this._timerId = null;
    }
  };
}
