import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class ModalService extends Service {
  @service catalog;

  @tracked product = null;
  @tracked isOpen = false;
  @tracked qty = 1;

  openProduct = (product) => {
    if (!product) return;
    this.product = product;
    this.qty = 1;
    this.isOpen = true;
  };

  close = () => {
    this.isOpen = false;
    this.product = null;
  };

  changeQty = (delta) => {
    const stockMax = Number(this.product?.stock ?? 25);
    const next = this.qty + delta;
    if (next >= 1 && next <= stockMax) {
      this.qty = next;
    }
  };

  get relatedProducts() {
    if (!this.product) return [];
    return this.catalog.products
      .filter(
        (p) =>
          p.id !== this.product.id && p.categoria === this.product.categoria
      )
      .slice(0, 3);
  }
}
