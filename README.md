# DERMAKOR — Proyecto Final Full Stack (Ember.js 7 + Express REST MVC + PostgreSQL)

Plataforma e-commerce dermocosmética **DERMAKOR** reorganizada en arquitectura limpia de monorepositorio (`backend/`, `frontend/`, `docs/`), construida con **Ember.js 7 Octane (`@embroider/vite`)** en el cliente, API REST **Node.js + Express + Prisma ORM** en el servidor y base de datos relacional **Supabase PostgreSQL**.

## Enlaces de Producción
- **Frontend SPA (Ember.js en GitHub Pages):** https://andrey1890.github.io/ProyectofinalDermakor/
- **API REST Backend (Vercel):** https://dermakorbackendapi.vercel.app
- **Estado y Salud API + BD:** https://dermakorbackendapi.vercel.app/api/status
- **Pipelines CI/CD:** https://github.com/Andrey1890/ProyectofinalDermakor/actions

---

## Estructura Limpia del Repositorio (Sin Carpetas Duplicadas)

```text
ProyectofinalDermakor/
├── .github/workflows/
│   ├── ci.yml                     # CI Frontend (ESLint + TemplateLint + QUnit) & Backend (Prisma + node:test)
│   └── deploy-pages.yml           # CD automático de frontend/dist hacia GitHub Pages
├── backend/                       # API REST Express MVC + Prisma ORM + Supabase PostgreSQL
│   ├── api/index.js               # Entrypoint serverless Vercel
│   ├── prisma/                    # schema.prisma (30 tablas), migraciones SQL y seed.js
│   ├── src/
│   │   ├── config/                # Variables de entorno y Singletons BD/Supabase
│   │   ├── controllers/           # Controladores REST (auth, productos, pedidos, 30 entidades)
│   │   ├── middlewares/           # Chain of Responsibility (JWT, RBAC, CORS, Helmet, sanitize, hash)
│   │   ├── models/                # Repositorios y Factory sobre Prisma ORM (0 SQL crudo)
│   │   └── routes/                # Rutas públicas y protegidas por rol (admin / user)
│   ├── tests/security.test.js     # Pruebas unitarias nativas (node:test) de seguridad/CORS/JWT/bcrypt
│   ├── .env.example
│   └── package.json
├── frontend/                      # Aplicación SPA Ember.js 7 + Vite
│   ├── app/
│   │   ├── components/            # 9 componentes Glimmer .gjs (catálogo, tarjetas, modales, admin CRUD)
│   │   ├── controllers/           # Estado y manejo de query params/checkout/pago
│   │   ├── modifiers/             # trap-focus.js (accesibilidad WCAG en modales)
│   │   ├── routes/                # Rutas protegidas (checkout, pago, admin) y modelos de ruta
│   │   ├── services/              # Estado reactivo @tracked (api, auth, cart, catalog, modal, toast)
│   │   ├── styles/app.css         # Sistema visual DERMAKOR sin estilos inline
│   │   ├── templates/             # 13 plantillas strict-mode .gjs
│   │   └── utils/dermakor.js      # Validadores (Luhn, Cédula/RUC, teléfono, exp JWT) y sanitización
│   ├── config/                    # Configuración de entornos (API URL, hash routing, base URL)
│   ├── public/                    # Activos WebP (182 imágenes) y respaldo JSON
│   ├── tests/unit/                # Pruebas unitarias QUnit (utils + auth/cart/catalog services)
│   ├── .env.example
│   ├── boot.js
│   ├── index.html                 # CSP estricta + preconnect + preload responsivo
│   └── vite.config.mjs
└── docs/
    └── ARQUITECTURA_Y_SEGURIDAD.md
```

---

## Cumplimiento Técnico y Académico (Clases 12–16)
1. **Seguridad OWASP Top 10:**
   - **A01 Broken Access Control:** Autenticación JWT (`Authorization: Bearer`) + RBAC (`admin` / `user`) en Express y rutas protegidas en Ember (`checkout`, `pago`, `admin`).
   - **A02 Cryptographic Failures:** Contraseñas cifradas con `bcryptjs` (costo 10); frontend sin `localStorage` para tokens (`sessionStorage` + rechazo estricto de tokens sin `exp`) y limpieza de datos sensibles al salir de pago o cerrar sesión.
   - **A03 Injection & XSS:** Plantillas Glimmer con escape contextual automático (`0 innerHTML`, `0 htmlSafe`), consultas parametrizadas vía Prisma ORM (`0 SQL crudo`) y sanitización de entradas (`SanitizeChainHandler` + `sanitizeInput`).
   - **A05 Security Misconfiguration:** `Helmet`, CORS estricto por lista de orígenes (`https://andrey1890.github.io`, sin `*` en producción) y Content Security Policy en `<meta>`.
2. **Optimización de Rendimiento:** Eliminación de paquetes no utilizados (`@warp-drive/*`, `ember-welcome-page`, `store.js`), sourcemaps `hidden` en Vite, imágenes `.webp` con `srcset` responsivo (`400w` / `800w`) y caché TTL `60 s` con deduplicación en `CatalogService`.
3. **Pruebas Automatizadas y Análisis Estático:**
   - Frontend: `npm run lint:js` (`ESLint`), `npm run lint:hbs` (`ember-template-lint`) y `npm test` (`14` pruebas QUnit en `tests/unit/`).
   - Backend: `npx prisma validate` y `npm test` (`node --test tests/security.test.js`).

## Comandos de Verificación Local
```bash
# Backend
cd backend && npm ci && npm test

# Frontend (ESLint + TemplateLint + Servidor Vite)
cd frontend && npm ci && npm run lint:js && npm run lint:hbs && npm start
```
