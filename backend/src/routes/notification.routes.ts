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

// GET /api/v1/notifications?page=&limit=&unread=true
router.get(
  "/notifications",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);
      const { page, limit, skip } = parsePagination(req.query, 20, 50);
      const onlyUnread = req.query.unread === "true";

      const where = {
        user_id: userId,
        ...(onlyUnread ? { is_read: false } : {}),
      };

      const [items, total, unread] = await Promise.all([
        prisma.notifications.findMany({
          where,
          orderBy: { created_at: "desc" },
          skip,
          take: limit,
        }),
        prisma.notifications.count({ where }),
        prisma.notifications.count({
          where: { user_id: userId, is_read: false },
        }),
      ]);

      res.status(200).json({
        success: true,
        message: "Notifikasi berhasil diambil",
        data: serializeBigInt(items),
        unread_count: unread,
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

// GET /api/v1/notifications/unread-count
router.get(
  "/notifications/unread-count",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const count = await prisma.notifications.count({
        where: { user_id: BigInt(req.user!.id), is_read: false },
      });
      res.status(200).json({ success: true, data: { unread_count: count } });
    } catch (error) {
      next(error);
    }
  }
);

// PATCH /api/v1/notifications/read-all
router.patch(
  "/notifications/read-all",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const result = await prisma.notifications.updateMany({
        where: { user_id: BigInt(req.user!.id), is_read: false },
        data: { is_read: true, read_at: new Date() },
      });
      res.status(200).json({
        success: true,
        message: "Semua notifikasi ditandai sudah dibaca",
        data: { updated: result.count },
      });
    } catch (error) {
      next(error);
    }
  }
);

// PATCH /api/v1/notifications/:id/read
router.patch(
  "/notifications/:id/read",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID notifikasi tidak valid");

      const result = await prisma.notifications.updateMany({
        where: { id, user_id: BigInt(req.user!.id) },
        data: { is_read: true, read_at: new Date() },
      });

      if (result.count === 0) {
        throw new HttpError(404, "Notifikasi tidak ditemukan");
      }

      res.status(200).json({
        success: true,
        message: "Notifikasi ditandai sudah dibaca",
      });
    } catch (error) {
      next(error);
    }
  }
);

// DELETE /api/v1/notifications/:id
router.delete(
  "/notifications/:id",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID notifikasi tidak valid");

      const result = await prisma.notifications.deleteMany({
        where: { id, user_id: BigInt(req.user!.id) },
      });

      if (result.count === 0) {
        throw new HttpError(404, "Notifikasi tidak ditemukan");
      }

      res.status(200).json({ success: true, message: "Notifikasi dihapus" });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
