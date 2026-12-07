const test = require("node:test");
const assert = require("node:assert/strict");

process.env.JWT_SECRET = process.env.JWT_SECRET || "unit_test_jwt_secret_2026";
process.env.NODE_ENV = "test";

const { SanitizeChainHandler } = require("../src/middlewares/sanitize.middleware");
const { ProductoBodyHandler, validateIdMiddleware } = require("../src/middlewares/validate.middleware");
const {
  hashPasswordBcrypt,
  verifyPassword,
  generateSkuHash,
} = require("../src/middlewares/hash.middleware");
const { CorsChainHandler, isOriginAllowed } = require("../src/middlewares/cors.middleware");
const {
  signJwtToken,
  AuthenticateJwtHandler,
  AuthorizeRolesHandler,
} = require("../src/middlewares/auth.middleware");

function createMockRes() {
  return {
    statusCode: 200,
    headers: {},
    body: null,
    setHeader(k, v) {
      this.headers[k] = v;
    },
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
    end() {
      return this;
    },
  };
}

test("SanitizeChainHandler elimina etiquetas script, URIs javascript y conserva clave", () => {
  const handler = new SanitizeChainHandler();
  const req = {
    body: {
      nombre: "  <script>alert(1)</script>Ana <b>Pérez</b> ",
      web: "javascript:alert(1)",
      clave: "Secret<123>!",
    },
    query: {
      q: "exoface -- comentario /*sql*/",
    },
    params: {},
  };
  const res = createMockRes();
  let nextCalled = false;

  handler.process(req, res, () => {
    nextCalled = true;
  });

  assert.equal(nextCalled, true);
  assert.equal(req.body.nombre, "Ana Pérez");
  assert.equal(req.body.web, "alert(1)");
  assert.equal(req.body.clave, "Secret<123>!");
  assert.equal(req.query.q, "exoface  comentario");
});

test("HashChainHandler genera bcrypt válido, verifica contraseñas y sku_hash determinista", () => {
  const hash = hashPasswordBcrypt("Admin123!");
  assert.match(hash, /^\$2[aby]\$10\$/);
  assert.equal(verifyPassword("Admin123!", hash), true);
  assert.equal(verifyPassword("WrongPass!", hash), false);

  const sku1 = generateSkuHash("EXOFACE-30ML");
  const sku2 = generateSkuHash("EXOFACE-30ML");
  assert.match(sku1, /^sku-[A-F0-9]{16}$/);
  assert.equal(sku1, sku2);
});

test("CorsChainHandler permite GitHub Pages y bloquea orígenes no autorizados", () => {
  assert.equal(isOriginAllowed("https://andrey1890.github.io"), true);
  assert.equal(isOriginAllowed("https://evil.example.com"), false);

  const cors = new CorsChainHandler();
  const blockedReq = { method: "GET", headers: { origin: "https://evil.example.com" } };
  const blockedRes = createMockRes();
  cors.process(blockedReq, blockedRes, () => {});
  assert.equal(blockedRes.statusCode, 403);
  assert.equal(blockedRes.body.code, "CORS_FORBIDDEN");
});

test("JWT Auth y RBAC protegen endpoints administrativos contra usuarios sin rol admin", () => {
  const auth = new AuthenticateJwtHandler();
  const adminOnly = new AuthorizeRolesHandler(["admin"]);

  assert.throws(
    () => auth.process({ headers: {} }, createMockRes(), () => {}),
    (err) => err.statusCode === 401
  );

  const userToken = signJwtToken({ id_usuario: "U10", role: "user", correo: "u@test.com" });
  const userReq = { headers: { authorization: `Bearer ${userToken}` } };
  auth.process(userReq, createMockRes(), () => {});
  assert.equal(userReq.user.role, "user");

  assert.throws(
    () => adminOnly.process(userReq, createMockRes(), () => {}),
    (err) => err.statusCode === 403
  );

  const adminToken = signJwtToken({ id_usuario: "U01", id_rol: "ROL0000001", correo: "admin@dermakor.com" });
  const adminReq = { headers: { authorization: `Bearer ${adminToken}` } };
  auth.process(adminReq, createMockRes(), () => {});
  let allowed = false;
  adminOnly.process(adminReq, createMockRes(), () => {
    allowed = true;
  });
  assert.equal(allowed, true);
});

test("ProductoBodyHandler rechaza caracteres UTF-8 corruptos (mojibake) y valida precio positivo", () => {
  const handler = new ProductoBodyHandler({ partial: false });
  assert.throws(
    () =>
      handler.process(
        { body: { nombre: "S\uFFFDrum Bio-Retinol", precio: 48 } },
        createMockRes(),
        () => {}
      ),
    (err) => err.statusCode === 400 && err.code === "VALIDATION_UTF8"
  );

  let passed = false;
  handler.process(
    { body: { nombre: "Sérum Bio-Retinol Liposomado 50ml", precio: 48, stock: 12 } },
    createMockRes(),
    () => {
      passed = true;
    }
  );
  assert.equal(passed, true);
});

test("validateIdMiddleware acepta claves compuestas de detalle (COM0000001:PRD0000001)", () => {
  let ok = false;
  validateIdMiddleware({ params: { id: "COM0000001:PRD0000001" } }, createMockRes(), (err) => {
    if (!err) ok = true;
  });
  assert.equal(ok, true);
});
