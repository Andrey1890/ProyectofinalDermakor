import Controller from '@ember/controller';
import { service } from '@ember/service';
import { assetUrl } from 'dermakor-ember/utils/dermakor';

const HOME_FAQS = [
  {
    pregunta: '¿Necesito registrarme para comprar y facturar?',
    respuesta:
      'Sí. Para garantizar la emisión correcta de tu factura electrónica con R.U.C./Cédula y asegurar el rastreo de tu envío mediante Servientrega, es obligatorio registrar tu cuenta de cliente.',
  },
  {
    pregunta: '¿Qué precio se muestra para uso en casa?',
    respuesta:
      'Se muestra el PVP oficial del catálogo 2026. Los precios para profesionales están identificados de forma diferenciada en su respectiva categoría.',
  },
  {
    pregunta: '¿Cómo se cotiza el costo del envío?',
    respuesta:
      'Contamos con cotizaciones transparentes según tu ubicación: Servientrega Urbano ($3.75), Servientrega Nacional ($6.50), Envío Express Motorizado ($5.25) o Retiro Gratuito en la distribuidora de Quito.',
  },
  {
    pregunta: '¿Dónde encuentro las indicaciones de uso?',
    respuesta:
      'En cada ficha de producto tienes disponible el apartado "Antes de usarlo" y los principios activos formulados por los laboratorios Dermclar.',
  },
];

const QUICK_CATEGORIES = [
  { cat: 'Limpieza', sup: 'DERMCLAR', nom: 'Limpieza' },
  { cat: 'Hidratación', sup: 'DERMCLAR', nom: 'Hidratación' },
  { cat: 'Cuidado facial', sup: 'DERMCLAR', nom: 'Cuidado facial' },
  { cat: 'Protección solar', sup: 'DERMCLAR', nom: 'Protección solar' },
  { cat: 'Corporal', sup: 'MEDICAL SKIN', nom: 'Corporal' },
  { cat: 'Metaloterapia', sup: 'PROFESIONAL', nom: 'Metaloterapia' },
];

export default class IndexController extends Controller {
  @service catalog;
  @service router;

  faqs = HOME_FAQS;
  quickCategories = QUICK_CATEGORIES;

  get heroMainSrc() {
    return assetUrl('images/hero_dermakor.webp');
  }

  get heroSrcset() {
    return `${assetUrl('images/hero_dermakor-480.webp')} 480w, ${assetUrl('images/hero_dermakor.webp')} 960w`;
  }

  get featuredHome() {
    const prods = this.catalog.products;
    const preferredIds = [
      'exoface-casa',
      'aqua-piel-3ah',
      'agua-micelar-sensible',
      'dd-cream-color',
    ];
    const picked = preferredIds
      .map((id) => prods.find((p) => p.id === id))
      .filter(Boolean);
    if (picked.length > 0) return picked;
    return prods.filter((p) => p.tipoUso === 'casa').slice(0, 4);
  }

  get exosomasList() {
    const prods = this.catalog.products;
    const ids = ['exolumine-casa', 'exoblemish-casa', 'exohair-casa'];
    return ids.map((id) => prods.find((p) => p.id === id)).filter(Boolean);
  }

  get proTeasers() {
    const prods = this.catalog.products;
    const ids = ['dermclar-firm-pro', 'dermclar-obes-pro'];
    const picked = ids.map((id) => prods.find((p) => p.id === id)).filter(Boolean);
    if (picked.length > 0) return picked;
    return prods.filter((p) => p.tipoUso === 'profesional').slice(0, 2);
  }
}
