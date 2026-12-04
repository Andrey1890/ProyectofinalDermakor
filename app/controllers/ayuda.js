import Controller from '@ember/controller';

const AYUDA_FAQS = [
  {
    pregunta: '¿Necesito registrarme para comprar y facturar?',
    respuesta:
      'Sí. Para garantizar la emisión correcta de tu factura electrónica con R.U.C./Cédula y asegurar el rastreo de tu envío mediante Servientrega, es obligatorio registrar tu cuenta de cliente.',
  },
  {
    pregunta: '¿Qué precio se muestra para uso en casa y uso profesional?',
    respuesta:
      'En la línea de uso en casa se muestra el PVP oficial del catálogo 2026. Los precios de cabina para especialistas están identificados de forma diferenciada en la sección Profesional.',
  },
  {
    pregunta: '¿Cuáles son los tiempos y costos de envío a nivel nacional?',
    respuesta:
      'Contamos con envíos por Servientrega Urbano ($3.75, 24 a 48h), Servientrega Nacional ($6.50, 48 a 72h), Envío Express Motorizado el mismo día ($5.25) y retiro sin costo en nuestra oficina de Quito.',
  },
  {
    pregunta: '¿Dónde encuentro las indicaciones y principios activos de cada producto?',
    respuesta:
      'Al hacer clic en cualquier producto puedes consultar su ficha completa con los principios activos, beneficios clínicos e instrucciones detalladas de aplicación.',
  },
];

export default class AyudaController extends Controller {
  faqs = AYUDA_FAQS;
}
