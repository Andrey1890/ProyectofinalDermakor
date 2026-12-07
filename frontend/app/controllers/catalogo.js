import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';

export default class CatalogoController extends Controller {
  @service catalog;

  queryParams = ['q', 'cat', 'uso', 'marca', 'min', 'max', 'orden', 'page'];

  @tracked q = null;
  @tracked cat = null;
  @tracked uso = null;
  @tracked marca = null;
  @tracked min = null;
  @tracked max = null;
  @tracked orden = 'recomendados';
  @tracked page = 1;

  updateParams = (patch) => {
    for (const [key, val] of Object.entries(patch)) {
      this[key] = val;
    }
  };
}
