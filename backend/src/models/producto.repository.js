const fs = require("fs");
const path = require("path");
const { getSupabaseSingleton } = require("../config/supabase.singleton");
const { HttpAppError } = require("../middlewares/error.middleware");
const {
  ProductoFactory,
  ProductoModelSingleton,
  slugify,
  normalizeText
} = require("./producto.model");

const SINGLETON_TOKEN = Symbol("ProductoRepository");
const BACKUP_JSON_CANDIDATES = [
  path.resolve(__dirname, "../../../frontend/public/data/productos.json"),
  path.resolve(__dirname, "../../../frontend/assets/data/productos.json"),
  path.resolve(__dirname, "../../../frontend/data/productos.json"),
  path.resolve(__dirname, "../../frontend-client/data/productos.json")
];

/**
 * Patron Singleton + Repository: encapsula todo acceso CRUD al catalogo
 * usando Prisma ORM sobre Supabase PostgreSQL (sin SQL crudo).
 */
class ProductoRepository {
  static #instance = null;
  #db;
  #modelHelper;

  constructor(token) {
    if (token !== SINGLETON_TOKEN) {
      throw new Error("Use ProductoRepository.getInstance().");
    }
    this.#db = getSupabaseSingleton();
    this.#modelHelper = ProductoModelSingleton.getInstance();
  }

  static getInstance() {
    if (!ProductoRepository.#instance) {
      ProductoRepository.#instance = new ProductoRepository(SINGLETON_TOKEN);
    }
    return ProductoRepository.#instance;
  }

  #readLocalBackup() {
    const foundPath = BACKUP_JSON_CANDIDATES.find((candidate) => fs.existsSync(candidate));
    if (!foundPath) {
      return [];
    }
    const raw = JSON.parse(fs.readFileSync(foundPath, "utf8"));
    return Array.isArray(raw) ? raw.map((item) => ProductoFactory.createFromJson(item).toDTO()) : [];
  }

  #mapPrismaProductRow(row, reservadoByLote = new Map()) {
    const imgs = Array.isArray(row.ProductoImagenes)
      ? [...row.ProductoImagenes]
      : (row.ProductoImagenes ? [row.ProductoImagenes] : []);
    imgs.sort((a, b) => {
      const aPort = String(a.img_es_portada || "").trim() === "S" ? 0 : 1;
      const bPort = String(b.img_es_portada || "").trim() === "S" ? 0 : 1;
      if (aPort !== bPort) return aPort - bPort;
      return Number(a.img_orden || 1) - Number(b.img_orden || 1);
    });

    const lotes = Array.isArray(row.Lotes)
      ? row.Lotes
      : (row.Lotes ? [row.Lotes] : []);
    let stock = 0;
    let stockReservado = 0;
    for (const lote of lotes) {
      const est = String(lote.lot_estado || "").trim();
      if (est === "ACTIVO" || est === "DISPONIBLE") {
        stock += Number(lote.lot_stock_actual || 0);
      }
      stockReservado += reservadoByLote.get(String(lote.id_lote || "").trim()) || 0;
    }

    const precio =
      row.pro_precio && typeof row.pro_precio.toNumber === "function"
        ? row.pro_precio.toNumber()
        : Number(row.pro_precio || 0);

    return {
      id_producto_db: row.id_producto,
      pro_codigo: row.pro_codigo,
      pro_nombre: row.pro_nombre,
      pro_descripcion: row.pro_descripcion,
      pro_precio: precio,
      cat_nombre: row.Categorias?.cat_nombre || "",
      img_url: String(imgs[0]?.img_url || "").trim(),
      stock,
      stock_reservado: stockReservado,
      stock_fisico: stock + stockReservado
    };
  }

  async findAll(filters = {}) {
    try {
      const prisma = this.#db.getPrisma();
      const [rows, ordenesSalida, ordenSalidaDetalle] = await Promise.all([
        prisma.productos.findMany({
          include: {
            Categorias: true,
            ProductoImagenes: true,
            Lotes: true
          },
          orderBy: { id_producto: "asc" }
        }),
        prisma.ordenesSalida.findMany(),
        prisma.ordenSalidaDetalle.findMany()
      ]);

      const reservadoOsaIds = new Set(
        (Array.isArray(ordenesSalida) ? ordenesSalida : [])
          .filter((o) => String(o.osa_estado || "").trim().toUpperCase() === "RESERVADO")
          .map((o) => String(o.id_orden_salida || "").trim())
      );
      const reservadoByLote = new Map();
      for (const det of Array.isArray(ordenSalidaDetalle) ? ordenSalidaDetalle : []) {
        if (!reservadoOsaIds.has(String(det.id_orden_salida || "").trim())) continue;
        const idLote = String(det.id_lote || "").trim();
        reservadoByLote.set(idLote, (reservadoByLote.get(idLote) || 0) + Number(det.osd_cantidad_despachada || 0));
      }

      const catalog = (Array.isArray(rows) ? rows : [])
        .filter((r) => String(r.pro_estado || "").trim() === "ACTIVO")
        .map((r) => ProductoFactory.createFromDbRow(this.#mapPrismaProductRow(r, reservadoByLote)).toDTO());

      return this.#modelHelper.filterProducts(catalog, filters);
    } catch (error) {
      console.warn("[ProductoRepository] Fallback a JSON local por error Prisma/Supabase:", error.message);
      return this.#modelHelper.filterProducts(this.#readLocalBackup(), filters);
    }
  }

  async findByIdOrSlug(identifier) {
    const key = normalizeText(identifier);
    if (!key) {
      return null;
    }
    const all = await this.findAll();
    return (
      all.find(
        (p) =>
          normalizeText(p.id) === key ||
          normalizeText(p.id_producto_db) === key
      ) || null
    );
  }

  async create(payload = {}) {
    const model = ProductoFactory.createFromJson(payload);
    if (!model.id) {
      model.id = slugify(model.nombre);
    }

    return this.#db.withTransaction(async (tx) => {
      const cats = await tx.categorias.findMany();
      const matchedCat = (Array.isArray(cats) ? cats : []).find(
        (c) => normalizeText(c.cat_nombre) === normalizeText(model.categoria)
      );
      const idCategoria = String(matchedCat?.id_categoria || "CAT0000005").trim();

      const idProducto = await this.#db.nextId(tx, "Productos", "id_producto", "PRD");
      const seqNum = idProducto.replace("PRD", "").slice(-3);
      const proCodigo = model.codigo || `DK-2026-${seqNum}`;
      const proDescripcion = ProductoFactory.toDbMetaPayload(model);

      await tx.productos.create({
        data: {
          id_producto: idProducto,
          id_categoria: idCategoria,
          pro_codigo: proCodigo,
          pro_nombre: model.nombre,
          pro_descripcion: proDescripcion,
          pro_precio: model.precio,
          pro_estado: "ACTIVO"
        }
      });

      if (model.imagen) {
        const idImagen = await this.#db.nextId(tx, "ProductoImagenes", "id_imagen", "IMG");
        await tx.productoImagenes.create({
          data: {
            id_imagen: idImagen,
            id_producto: idProducto,
            img_url: model.imagen,
            img_orden: 1,
            img_es_portada: "S"
          }
        });
      }

      if (model.stock > 0) {
        const idLote = await this.#db.nextId(tx, "Lotes", "id_lote", "LOT");
        const today = new Date();
        const exp = new Date(today.getTime() + 18 * 30 * 24 * 60 * 60 * 1000);
        await tx.lotes.create({
          data: {
            id_lote: idLote,
            id_producto: idProducto,
            id_sede: "SED0000001",
            lot_numero: `LOT-QTO-${seqNum}`,
            lot_fecha_fabricacion: today,
            lot_fecha_caducidad: exp,
            lot_stock_actual: model.stock,
            lot_estado: "ACTIVO"
          }
        });
      }

      model.id_producto_db = idProducto;
      model.codigo = proCodigo;
      return model.toDTO();
    });
  }

  async update(identifier, patch = {}) {
    const existing = await this.findByIdOrSlug(identifier);
    if (!existing) {
      throw new HttpAppError(404, `Producto '${identifier}' no encontrado.`, "PRODUCT_NOT_FOUND");
    }

    const merged = ProductoFactory.createFromJson({
      ...existing,
      ...patch,
      id_producto_db: existing.id_producto_db
    });
    const proDescripcion = ProductoFactory.toDbMetaPayload(merged);

    await this.#db.withTransaction(async (tx) => {
      const updateData = {
        pro_nombre: merged.nombre,
        pro_descripcion: proDescripcion,
        pro_precio: merged.precio
      };

      if (patch.categoria) {
        const cats = await tx.categorias.findMany();
        const matchedCat = (Array.isArray(cats) ? cats : []).find(
          (c) => normalizeText(c.cat_nombre) === normalizeText(merged.categoria)
        );
        if (matchedCat?.id_categoria) {
          updateData.id_categoria = String(matchedCat.id_categoria).trim();
        }
      }

      await tx.productos.update({
        where: { id_producto: existing.id_producto_db },
        data: updateData
      });

      if (patch.imagen !== undefined) {
        const imgUpdate = await tx.productoImagenes.updateMany({
          where: { id_producto: existing.id_producto_db },
          data: { img_url: merged.imagen }
        });
        if (!imgUpdate || imgUpdate.count === 0) {
          const idImagen = await this.#db.nextId(tx, "ProductoImagenes", "id_imagen", "IMG");
          await tx.productoImagenes.create({
            data: {
              id_imagen: idImagen,
              id_producto: existing.id_producto_db,
              img_url: merged.imagen,
              img_orden: 1,
              img_es_portada: "S"
            }
          });
        }
      }

      if (patch.stock !== undefined && Number.isFinite(Number(patch.stock))) {
        const targetStock = Math.max(0, Number.parseInt(String(patch.stock), 10));
        const allLots = await tx.lotes.findMany({
          where: { id_producto: existing.id_producto_db }
        });
        const activeLots = (Array.isArray(allLots) ? allLots : [])
          .filter((l) => {
            const est = String(l.lot_estado || "").trim().toUpperCase();
            return est === "ACTIVO" || est === "DISPONIBLE";
          })
          .sort((a, b) => new Date(a.lot_fecha_caducidad).getTime() - new Date(b.lot_fecha_caducidad).getTime());

        const currentDisp = activeLots.reduce((acc, l) => acc + Number(l.lot_stock_actual || 0), 0);
        const delta = targetStock - currentDisp;
        const touchedLots = [];

        if (delta > 0) {
          if (activeLots.length > 0) {
            const targetLot = activeLots[activeLots.length - 1];
            const idLote = String(targetLot.id_lote).trim();
            await tx.lotes.update({
              where: { id_lote: idLote },
              data: { lot_stock_actual: { increment: delta } }
            });
            touchedLots.push({ id_lote: idLote, qty: delta });
          } else {
            const idLote = await this.#db.nextId(tx, "Lotes", "id_lote", "LOT");
            const seq = idLote.replace("LOT", "").slice(-4);
            const today = new Date();
            const exp = new Date(today.getTime() + 18 * 30 * 24 * 60 * 60 * 1000);
            await tx.lotes.create({
              data: {
                id_lote: idLote,
                id_producto: existing.id_producto_db,
                id_sede: "SED0000001",
                lot_numero: `LOT-ADJ-${seq}`,
                lot_fecha_fabricacion: today,
                lot_fecha_caducidad: exp,
                lot_stock_actual: delta,
                lot_estado: "ACTIVO"
              }
            });
            touchedLots.push({ id_lote: idLote, qty: delta });
          }
        } else if (delta < 0) {
          let remaining = Math.abs(delta);
          for (const lote of activeLots) {
            if (remaining <= 0) break;
            const lotStock = Number(lote.lot_stock_actual || 0);
            if (lotStock <= 0) continue;
            const take = Math.min(remaining, lotStock);
            const idLote = String(lote.id_lote).trim();
            await tx.lotes.update({
              where: { id_lote: idLote },
              data: { lot_stock_actual: { decrement: take } }
            });
            touchedLots.push({ id_lote: idLote, qty: take });
            remaining -= take;
          }
        }

        if (touchedLots.length > 0) {
          try {
            const [sedeRow, empRow] = await Promise.all([
              tx.sedes.findFirst({ where: { id_sede: "SED0000001" } }),
              tx.empleados.findFirst({ where: { id_empleado: "EMP0000001" } })
            ]);
            if (sedeRow && empRow) {
              const idAjuste = await this.#db.nextId(tx, "AjustesInventario", "id_ajuste", "AJU");
              const ajuNum = `AJU-2026-${idAjuste.replace("AJU", "").slice(-4)}`.slice(0, 15);
              await tx.ajustesInventario.create({
                data: {
                  id_ajuste: idAjuste,
                  id_sede: "SED0000001",
                  id_empleado: "EMP0000001",
                  aju_numero: ajuNum,
                  aju_tipo: delta > 0 ? "INGRESO" : "EGRESO",
                  aju_motivo: "EDICION_STOCK",
                  aju_observacion: `Ajuste stock producto ${existing.id_producto_db} (${currentDisp} -> ${targetStock})`.slice(0, 150)
                }
              });
              for (const touched of touchedLots) {
                await tx.ajusteDetalle.create({
                  data: {
                    id_ajuste: idAjuste,
                    id_lote: touched.id_lote,
                    ade_cantidad: touched.qty,
                    ade_observacion: `Edicion catalogo (${currentDisp} -> ${targetStock})`.slice(0, 100)
                  }
                });
              }
            }
          } catch (_auditErr) {
            // Mejor esfuerzo para trazabilidad en AjusteInventario si la DB tiene catalogos base completos
          }
        }
      }
    });

    return (await this.findByIdOrSlug(existing.id_producto_db)) || merged.toDTO();
  }

  async remove(identifier) {
    const existing = await this.findByIdOrSlug(identifier);
    if (!existing) {
      throw new HttpAppError(404, `Producto '${identifier}' no encontrado.`, "PRODUCT_NOT_FOUND");
    }

    const prisma = this.#db.getPrisma();
    await prisma.productos.update({
      where: { id_producto: existing.id_producto_db },
      data: { pro_estado: "INACTIVO" }
    });

    return {
      deleted: true,
      id: existing.id,
      id_producto_db: existing.id_producto_db
    };
  }
}

module.exports = {
  ProductoRepository,
  getProductoRepository: () => ProductoRepository.getInstance()
};
