import { Router } from "express";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import { serializeBigInt, parseId, HttpError } from "../utils/serialize.js";

const router = Router();

const MAX_ADDRESSES = 10;

function optStr(body: any, key: string, max: number): string | null | undefined {
  const v = body[key];
  if (v === undefined) return undefined;
  if (v === null || v === "") return null;
  if (typeof v !== "string" || v.trim().length > max) {
    throw new HttpError(400, `${key} tidak valid (maksimal ${max} karakter)`);
  }
  return v.trim();
}

function reqStr(body: any, key: string, max: number, label: string): string {
  const v = body[key];
  if (typeof v !== "string" || v.trim().length === 0 || v.trim().length > max) {
    throw new HttpError(400, `${label} wajib diisi (maksimal ${max} karakter)`);
  }
  return v.trim();
}

function validatePhone(phone: string) {
  if (!/^[0-9+\-\s()]+$/.test(phone)) {
    throw new HttpError(400, "Nomor telepon penerima tidak valid");
  }
}

// GET /api/v1/me/addresses
router.get(
  "/me/addresses",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const items = await prisma.user_addresses.findMany({
        where: { user_id: BigInt(req.user!.id) },
        orderBy: [{ is_default: "desc" }, { created_at: "desc" }],
      });
      res.status(200).json({
        success: true,
        message: "Alamat berhasil diambil",
        data: serializeBigInt(items),
      });
    } catch (error) {
      next(error);
    }
  }
);

// POST /api/v1/me/addresses
router.post(
  "/me/addresses",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const body = req.body ?? {};

      const recipientName = reqStr(body, "recipient_name", 100, "Nama penerima");
      const recipientPhone = reqStr(body, "recipient_phone", 20, "Telepon penerima");
      validatePhone(recipientPhone);
      const fullAddress = reqStr(body, "full_address", 1000, "Alamat lengkap");

      const data = {
        label: optStr(body, "label", 50) ?? null,
        recipient_name: recipientName,
        recipient_phone: recipientPhone,
        province: optStr(body, "province", 100) ?? null,
        city: optStr(body, "city", 100) ?? null,
        district: optStr(body, "district", 100) ?? null,
        village: optStr(body, "village", 100) ?? null,
        postal_code: optStr(body, "postal_code", 10) ?? null,
        full_address: fullAddress,
      };

      const created = await prisma.$transaction(async (tx) => {
        const count = await tx.user_addresses.count({ where: { user_id: userId } });

        if (count >= MAX_ADDRESSES) {
          throw new HttpError(400, `Maksimal ${MAX_ADDRESSES} alamat`);
        }

        // Alamat pertama otomatis menjadi default
        const makeDefault = body.is_default === true || count === 0;

        if (makeDefault) {
          await tx.user_addresses.updateMany({
            where: { user_id: userId, is_default: true },
            data: { is_default: false },
          });
        }

        return tx.user_addresses.create({
          data: { ...data, user_id: userId, is_default: makeDefault },
        });
      });

      res.status(201).json({
        success: true,
        message: "Alamat berhasil ditambahkan",
        data: serializeBigInt(created),
      });
    } catch (error) {
      next(error);
    }
  }
);

// PATCH /api/v1/me/addresses/:id
router.patch(
  "/me/addresses/:id",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const id = parseId(req.params.id, "ID alamat tidak valid");
      const body = req.body ?? {};

      const data: Record<string, any> = {};

      for (const [key, max] of [
        ["label", 50],
        ["province", 100],
        ["city", 100],
        ["district", 100],
        ["village", 100],
        ["postal_code", 10],
      ] as const) {
        const v = optStr(body, key, max);
        if (v !== undefined) data[key] = v;
      }

      if (body.recipient_name !== undefined) {
        data.recipient_name = reqStr(body, "recipient_name", 100, "Nama penerima");
      }
      if (body.recipient_phone !== undefined) {
        data.recipient_phone = reqStr(body, "recipient_phone", 20, "Telepon penerima");
        validatePhone(data.recipient_phone);
      }
      if (body.full_address !== undefined) {
        data.full_address = reqStr(body, "full_address", 1000, "Alamat lengkap");
      }

      const makeDefault = body.is_default === true;

      if (Object.keys(data).length === 0 && !makeDefault) {
        throw new HttpError(400, "Tidak ada data yang diubah");
      }

      const updated = await prisma.$transaction(async (tx) => {
        const existing = await tx.user_addresses.findFirst({
          where: { id, user_id: userId },
        });

        if (!existing) throw new HttpError(404, "Alamat tidak ditemukan");

        if (makeDefault) {
          await tx.user_addresses.updateMany({
            where: { user_id: userId, is_default: true },
            data: { is_default: false },
          });
          data.is_default = true;
        }

        data.updated_at = new Date();

        return tx.user_addresses.update({ where: { id }, data });
      });

      res.status(200).json({
        success: true,
        message: "Alamat berhasil diperbarui",
        data: serializeBigInt(updated),
      });
    } catch (error) {
      next(error);
    }
  }
);

// DELETE /api/v1/me/addresses/:id
router.delete(
  "/me/addresses/:id",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const id = parseId(req.params.id, "ID alamat tidak valid");

      await prisma.$transaction(async (tx) => {
        const existing = await tx.user_addresses.findFirst({
          where: { id, user_id: userId },
        });

        if (!existing) throw new HttpError(404, "Alamat tidak ditemukan");

        await tx.user_addresses.delete({ where: { id } });

        // Jika yang dihapus adalah default, jadikan alamat terbaru sebagai default
        if (existing.is_default) {
          const next = await tx.user_addresses.findFirst({
            where: { user_id: userId },
            orderBy: { created_at: "desc" },
          });
          if (next) {
            await tx.user_addresses.update({
              where: { id: next.id },
              data: { is_default: true },
            });
          }
        }
      });

      res.status(200).json({ success: true, message: "Alamat dihapus" });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
