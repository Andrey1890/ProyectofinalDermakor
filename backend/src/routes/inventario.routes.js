const express = require("express");
const inventarioController = require("../controllers/inventario.controller");
const { loggerMiddleware } = require("../middlewares/logger.middleware");
const { sanitizeMiddleware } = require("../middlewares/sanitize.middleware");
const { authenticateJwt, authorizeRoles } = require("../middlewares/auth.middleware");
const { validateIdMiddleware, ValidateIdHandler } = require("../middlewares/validate.middleware");

const router = express.Router();
const adminChain = [loggerMiddleware, sanitizeMiddleware, authenticateJwt, authorizeRoles("admin")];
const validateProductoParam = new ValidateIdHandler("idProducto").toMiddleware();

router.get("/compras", adminChain, inventarioController.listarCompras);
router.post("/compras", adminChain, inventarioController.crearCompra);
router.put("/compras/:id", [...adminChain, validateIdMiddleware], inventarioController.actualizarCompra);
router.post("/compras/:id/detalle", [...adminChain, validateIdMiddleware], inventarioController.agregarDetalleCompra);
router.put("/compras/:id/detalle/:idProducto", [...adminChain, validateIdMiddleware, validateProductoParam], inventarioController.actualizarDetalleCompra);
router.delete("/compras/:id/detalle/:idProducto", [...adminChain, validateIdMiddleware, validateProductoParam], inventarioController.eliminarDetalleCompra);
router.post("/compras/:id/recepcion", [...adminChain, validateIdMiddleware], inventarioController.recibirCompra);
router.post("/compras/:id/anular", [...adminChain, validateIdMiddleware], inventarioController.anularCompra);

router.post("/ajustes", adminChain, inventarioController.crearAjuste);
router.post("/ventas", adminChain, inventarioController.crearVentaAdmin);

router.get("/lotes", adminChain, inventarioController.listarLotes);
router.get("/kardex", adminChain, inventarioController.obtenerKardex);
router.get("/resumen", adminChain, inventarioController.obtenerResumen);

module.exports = router;
