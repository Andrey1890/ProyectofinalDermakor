# DERMAKOR - Tienda Oficial Dermocosmética 2026 (Ember.js 7 + Vite)

Frontend SPA moderno construido con **Ember.js 7 (`ember-source@7.4.0`) + `@embroider/vite`**, conectado en tiempo real a la API REST en Vercel (`https://dermakorbackendapi.vercel.app`) y desplegado en **GitHub Pages** mediante GitHub Actions.

## URLs de Producción
- **Frontend SPA (Ember.js):** https://andrey1890.github.io/ProyectofinalDermakor/
- **API REST Backend (Vercel + PostgreSQL/Prisma):** https://dermakorbackendapi.vercel.app
- **Repositorio GitHub:** https://github.com/Andrey1890/ProyectofinalDermakor

## Arquitectura y Mejoras de Seguridad / UX
- **Glimmer Strict Mode (`.gjs`) sin `innerHTML`:** Toda la interfaz se renderiza con plantillas declarativas y escape automático contra XSS (`0` usos de `innerHTML` / `htmlSafe`).
- **Content Security Policy (CSP) estricta:** `script-src 'self'`, `connect-src 'self' https://dermakorbackendapi.vercel.app`, `object-src 'none'`, `base-uri 'self'`, `form-action 'self'`.
- **Gestión segura de sesión JWT:** Token almacenado únicamente en `sessionStorage` (limpiando copias heredadas en `localStorage`), validación de expiración `exp`, auto-logout ante respuestas `401` y botón de acceso limpio (**"Entrar"**) sin cuentas de prueba expuestas.
- **Privacidad en Checkout y Pago:** Validación en memoria con algoritmo de Luhn y fecha de caducidad sin persistir números de tarjeta ni CVV, con limpieza automática al salir de la ruta (`resetController` / `willDestroy`).
- **Timeouts y Caché Resiliente:** Servicio central `ApiService` con `AbortController` (18s timeout) y `CatalogService` con caché en memoria + `sessionStorage` (TTL 60s), deduplicación de peticiones en vuelo y respaldo local (`data/productos.json`).
- **Accesibilidad WCAG 2.2 y Móvil Responsivo:** `trap-focus` en modales, enlace de salto seguro con `hash` routing, jerarquía estricta de encabezados (`h1 > h2 > h3`), imágenes WebP optimizadas sobre fondo `#FFFFFF`, cero desbordamiento horizontal en `375px`.

## Scripts Locales
```bash
npm install
npm run lint:js
npm run lint:hbs
npm start
```

## Despliegue CI/CD
El flujo [`.github/workflows/deploy-pages.yml`](.github/workflows/deploy-pages.yml) ejecuta `npm ci`, `npm run lint:js`, `npm run lint:hbs`, compila con `EMBER_BASE_URL=/ProyectofinalDermakor/ npm run build` en `ubuntu-latest` y publica `./dist` en GitHub Pages.
