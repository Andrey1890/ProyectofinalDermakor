import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { assetUrl, formatMoney } from 'dermakor-ember/utils/dermakor';

export default class ProductoController extends Controller {
  @service cart;
  @service catalog;

  @tracked qty = 1;

  get isPro() {
    return this.model?.tipoUso === 'profesional';
  }

  get stock() {
    return Number(this.model?.stock ?? 25);
  }

  get isOutOfStock() {
    return this.stock <= 0;
  }

  get imageSrc() {
    return assetUrl(this.model?.imagen || 'images/01_exoface.webp');
  }

  get relatedProducts() {
    if (!this.model) return [];
    return this.catalog.products
      .filter(
        (p) =>
          p.id !== this.model.id && p.categoria === this.model.categoria
      )
      .slice(0, 4);
  }

  get formattedPrice() {
    return formatMoney(this.model?.precio);
  }

  changeQty = (delta) => {
    const next = this.qty + delta;
    if (next >= 1 && next <= this.stock) {
      this.qty = next;
    }
  };

  addToCart = () => {
    if (!this.model) return;
    this.cart.addProduct(this.model, this.qty);
    this.qty = 1;
  };
}
