import { Router } from "express";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import {
  serializeBigInt,
  parseId,
  parsePagination,
  HttpError,
} from "../utils/serialize.js";

const router = Router();

const MAX_WISHLIST = 200;

// Hanya field aman untuk ditampilkan ke customer
const vehicleCard = {
  id: true,
  title: true,
  vehicle_code: true,
  price: true,
  status: true,
  year: true,
  mileage: true,
  transmission: true,
  fuel_type: true,
  vehicle_images: {
    where: { is_primary: true },
    take: 1,
    select: { image_url: true },
  },
} as const;

// GET /api/v1/me/wishlist
router.get(
  "/me/wishlist",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const { page, limit, skip } = parsePagination(req.query, 20, 50);

      const where = { user_id: userId, vehicles: { deleted_at: null } };

      const [items, total] = await Promise.all([
        prisma.wishlists.findMany({
          where,
          orderBy: { created_at: "desc" },
          skip,
          take: limit,
          include: { vehicles: { select: vehicleCard } },
        }),
        prisma.wishlists.count({ where }),
      ]);

      res.status(200).json({
        success: true,
        message: "Wishlist berhasil diambil",
        data: serializeBigInt(items),
        pagination: {
          page,
          limit,
          total,
          total_pages: Math.max(1, Math.ceil(total / limit)),
        },
      });
    } catch (error) {
      next(error);
    }
  }
);

// GET /api/v1/me/wishlist/ids   -> untuk menandai ikon hati di daftar kendaraan
router.get(
  "/me/wishlist/ids",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const rows = await prisma.wishlists.findMany({
        where: { user_id: BigInt(req.user!.id) },
        select: { vehicle_id: true },
      });
      res.status(200).json({
        success: true,
        data: rows.map((r) => r.vehicle_id.toString()),
      });
    } catch (error) {
      next(error);
    }
  }
);

// POST /api/v1/me/wishlist   body: { vehicle_id }
router.post(
  "/me/wishlist",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const vehicleId = parseId(req.body?.vehicle_id, "vehicle_id tidak valid");

      const vehicle = await prisma.vehicles.findFirst({
        where: { id: vehicleId, deleted_at: null },
        select: { id: true },
      });

      if (!vehicle) throw new HttpError(404, "Kendaraan tidak ditemukan");

      const existing = await prisma.wishlists.findUnique({
        where: { user_id_vehicle_id: { user_id: userId, vehicle_id: vehicleId } },
      });

      if (existing) {
        return res.status(200).json({
          success: true,
          message: "Kendaraan sudah ada di wishlist",
          data: serializeBigInt(existing),
        });
      }

      const count = await prisma.wishlists.count({ where: { user_id: userId } });
      if (count >= MAX_WISHLIST) {
        throw new HttpError(400, `Wishlist maksimal ${MAX_WISHLIST} kendaraan`);
      }

      const created = await prisma.wishlists.create({
        data: { user_id: userId, vehicle_id: vehicleId },
      });

      res.status(201).json({
        success: true,
        message: "Ditambahkan ke wishlist",
        data: serializeBigInt(created),
      });
    } catch (error) {
      next(error);
    }
  }
);

// DELETE /api/v1/me/wishlist/:vehicleId
router.delete(
  "/me/wishlist/:vehicleId",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const vehicleId = parseId(req.params.vehicleId, "ID kendaraan tidak valid");

      await prisma.wishlists.deleteMany({
        where: { user_id: BigInt(req.user!.id), vehicle_id: vehicleId },
      });

      // Idempotent: tetap sukses jika memang tidak ada
      res.status(200).json({ success: true, message: "Dihapus dari wishlist" });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
