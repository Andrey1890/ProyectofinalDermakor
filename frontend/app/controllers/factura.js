import Controller from '@ember/controller';
import { service } from '@ember/service';

export default class FacturaController extends Controller {
  @service cart;

  printInvoice = () => {
    if (typeof window !== 'undefined') {
      window.print();
    }
  };
}
