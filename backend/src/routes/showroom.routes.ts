import { Router } from "express";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  authorizeRoles,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import { serializeBigInt, HttpError } from "../utils/serialize.js";

const router = Router();

function publicShowroom(row: any) {
  if (!row) return null;
  const { updated_by, ...rest } = serializeBigInt(row);
  return rest;
}

// GET /api/v1/showroom  (publik: halaman Tentang / Kontak)
router.get("/showroom", async (_req, res, next) => {
  try {
    const row = await prisma.showroom_settings.findFirst({
      orderBy: { id: "asc" },
    });

    if (!row) throw new HttpError(404, "Pengaturan showroom belum dibuat");

    res.status(200).json({
      success: true,
      message: "Data showroom berhasil diambil",
      data: publicShowroom(row),
    });
  } catch (error) {
    next(error);
  }
});

function optStr(body: any, key: string, max: number) {
  const v = body[key];
  if (v === undefined) return undefined;
  if (v === null || v === "") return null;
  if (typeof v !== "string" || v.trim().length > max) {
    throw new HttpError(400, `${key} tidak valid (maksimal ${max} karakter)`);
  }
  return v.trim();
}

// PUT /api/v1/showroom  (admin / owner) - upsert satu baris pengaturan
router.put(
  "/showroom",
  verifyFirebaseToken,
  authorizeRoles("admin", "owner"),
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const body = req.body ?? {};
      const actorId = BigInt(req.user!.id);
      const data: Record<string, any> = {};

      if (body.showroom_name !== undefined) {
        if (
          typeof body.showroom_name !== "string" ||
          body.showroom_name.trim().length === 0 ||
          body.showroom_name.trim().length > 150
        ) {
          throw new HttpError(400, "Nama showroom wajib diisi (maksimal 150 karakter)");
        }
        data.showroom_name = body.showroom_name.trim();
      }

      for (const [key, max] of [
        ["description", 5000],
        ["address", 1000],
        ["phone", 25],
        ["email", 150],
        ["logo_url", 500],
        ["whatsapp_number", 25],
      ] as const) {
        const v = optStr(body, key, max);
        if (v !== undefined) data[key] = v;
      }

      if (data.email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(data.email)) {
        throw new HttpError(400, "Format email tidak valid");
      }

      if (data.whatsapp_number && !/^[0-9+]+$/.test(data.whatsapp_number)) {
        throw new HttpError(400, "Nomor WhatsApp hanya boleh angka dan tanda +");
      }

      if (body.opening_hours !== undefined) {
        if (
          body.opening_hours !== null &&
          (typeof body.opening_hours !== "object" ||
            JSON.stringify(body.opening_hours).length > 5000)
        ) {
          throw new HttpError(400, "opening_hours tidak valid");
        }
        data.opening_hours = body.opening_hours;
      }

      if (Object.keys(data).length === 0) {
        throw new HttpError(400, "Tidak ada data yang diubah");
      }

      data.updated_by = actorId;
      data.updated_at = new Date();

      const existing = await prisma.showroom_settings.findFirst({
        orderBy: { id: "asc" },
      });

      let saved;

      if (existing) {
        saved = await prisma.showroom_settings.update({
          where: { id: existing.id },
          data,
        });
      } else {
        if (!data.showroom_name) {
          throw new HttpError(400, "Nama showroom wajib diisi saat pertama kali dibuat");
        }
        saved = await prisma.showroom_settings.create({ data: data as any });
      }

      await prisma.activity_logs.create({
        data: {
          ip_address: req.ip || null,
          user_agent: req.get("user-agent") || null,
          user_id: actorId,
          action: "update",
          entity_type: "showroom_settings",
          entity_id: saved.id,
          new_values: serializeBigInt(data),
        },
      });

      res.status(200).json({
        success: true,
        message: "Pengaturan showroom berhasil disimpan",
        data: publicShowroom(saved),
      });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
