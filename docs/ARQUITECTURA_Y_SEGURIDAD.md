# Documentación Técnica y Funcional — DERMAKOR (Proyecto Final)

## 1. Descripción General del Sistema
**DERMAKOR** es una plataforma de comercio electrónico dermocosmético (líneas **Dermclar** y **Medical Skin**, uso en casa y cabina profesional) que integra un catálogo clínico de 90+ productos, carrito de compras reactivo con cálculo de IVA (15%), cupones promocionales, cotización de envíos en Ecuador, facturación electrónica formal y un panel administrativo completo con CRUD de productos, gestión de pedidos, Kárdex/lotes FEFO e inspección de las 30 tablas de base de datos.

## 2. Arquitectura de Tres Capas
- **Capa de Datos (Supabase PostgreSQL + Prisma ORM):** 30 modelos relacionales tipados (`Productos`, `Usuarios`, `Pedidos`, `PedidoDetalle`, `Lotes`, `Facturas`, `Pagos`, `Cupones`, `Sedes`, etc.) administrados en `backend/prisma/schema.prisma`.
- **Capa de Negocio / API REST (`backend/`):** Servidor Node.js + Express con patrón MVC + Singleton (`db.singleton.js`, `supabase.singleton.js`) + Repository Pattern (`base.repository.js`, `producto.repository.js`) + Factory (`model.factory.js`) + Chain of Responsibility en middlewares (`cors`, `sanitize`, `validate`, `auth`, `hash`, `pagination`, `logger`, `error`), desplegado en Vercel (`https://dermakorbackendapi.vercel.app`).
- **Capa de Presentación (`frontend/` — Ember.js 7 + Vite):** Single Page Application basada en componentes Glimmer (`.gjs`), servicios reactivos `@tracked` (`api`, `auth`, `cart`, `catalog`, `modal`, `toast`), modificadores accesibles (`trap-focus`) y rutas protegidas, desplegada en GitHub Pages (`https://andrey1890.github.io/ProyectofinalDermakor/`).

## 3. Seguridad Aplicada (OWASP Top 10)
| Riesgo OWASP Top 10 | Riesgo en DERMAKOR | Mitigación Implementada |
| :--- | :--- | :--- |
| **A01:2021 Broken Access Control** | Acceso indebido a inventario, pedidos o administración sin rol válido | Middlewares `AuthenticateJwtHandler` y `AuthorizeRolesHandler(['admin'])` en backend; guardas `beforeModel()` en rutas Ember `checkout`, `pago` y `admin` + verificación de propiedad en pedidos. |
| **A02:2021 Cryptographic Failures** | Exposición de contraseñas o tokens JWT persistentes | Hashing `bcryptjs` factor `10` en `hash.middleware.js`; almacenamiento de JWT solo en `sessionStorage` con purga automática de `localStorage`, rechazo estricto de tokens sin `exp` en `isJwtExpired()` y limpieza total de PII al cerrar sesión o salir de `/pago`. |
| **A03:2021 Injection & XSS** | Inyección de scripts HTML/JS o SQL en catálogos, búsqueda y formularios | Reemplazo de `54` ocurrencias `innerHTML` por plantillas Glimmer Strict Mode (`0` `innerHTML`), `SanitizeChainHandler` + `sanitizeInput()`, validación estricta de Cédula/RUC/teléfono y consultas 100% parametrizadas con Prisma ORM. |
| **A05:2021 Security Misconfiguration** | Orígenes CORS abiertos (`*`), fuga de cabeceras y scripts externos no confiables | Cabeceras `Helmet` en Express, `CorsChainHandler` restringido a orígenes explícitos (`https://andrey1890.github.io`), y `<meta http-equiv="Content-Security-Policy">` en `frontend/index.html` (`script-src 'self'`, `object-src 'none'`). |

## 4. Endpoints Principales de la API REST
- **Públicos:** `GET /api/status`, `GET /api/productos`, `GET /api/productos/:id`, `GET /api/sedes`, `GET /api/cupon/:codigo`, `POST /api/auth/register`, `POST /api/auth/login`.
- **Autenticados (`user` / `admin`):** `POST /api/pedidos`, `GET /api/pedidos/mis-pedidos`, `GET /api/pedidos/:id`.
- **Administrativos (`admin`):** `POST/PUT/DELETE /api/productos`, `GET /api/pedidos`, `POST /api/pedidos/:id/aprobar`, `POST /api/pedidos/:id/cancelar`, `/api/v1/inventario/*`, `/api/v1/:entidad` (30 tablas).

## 5. Pruebas, Linting y Optimización Realizada
- **Pruebas Unitarias Frontend (Ember QUnit):** `tests/unit/utils/dermakor-test.js` y `tests/unit/services/{auth,cart,catalog}-test.js` (`14` pruebas, `57` aserciones).
- **Pruebas Unitarias Backend (`node:test`):** `backend/tests/security.test.js` (`4` suites verificando `SanitizeChainHandler`, `HashChainHandler`, `CorsChainHandler` y `JWT + RBAC`).
- **Análisis Estático:** `npm run lint:js` (`ESLint`) y `npm run lint:hbs` (`ember-template-lint`) con `0` errores en `59` archivos.
- **Optimización:** Se desinstalaron `@warp-drive/*` y `ember-welcome-page` (eliminando `app/services/store.js` que no se usaba) y se habilitaron `sourcemap: 'hidden'` en `vite.config.mjs`.
