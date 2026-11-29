import { Router } from "express";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  authorizeRoles,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import {
  serializeBigInt,
  parseId,
  parsePagination,
  HttpError,
} from "../utils/serialize.js";

const router = Router();

const ALLOWED_ROLES = ["user", "admin", "owner"];

const userSelect = {
  id: true,
  full_name: true,
  email: true,
  phone: true,
  profile_photo: true,
  is_active: true,
  last_login_at: true,
  created_at: true,
  deleted_at: true,
  user_roles_user_roles_user_idTousers: {
    select: { roles: { select: { role_name: true } } },
  },
} as const;

function shapeUser(u: any) {
  const { user_roles_user_roles_user_idTousers, ...rest } = u;
  return serializeBigInt({
    ...rest,
    roles: user_roles_user_roles_user_idTousers.map(
      (r: any) => r.roles.role_name
    ),
  });
}

function audit(req: AuthenticatedRequest) {
  return {
    ip_address: req.ip || null,
    user_agent: req.get("user-agent") || null,
    user_id: BigInt(req.user!.id),
  };
}

// GET /api/v1/users?search=&role=&active=&page=&limit=   (admin / owner)
router.get(
  "/users",
  verifyFirebaseToken,
  authorizeRoles("admin", "owner"),
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const { page, limit, skip } = parsePagination(req.query, 20, 100);
      const search =
        typeof req.query.search === "string" ? req.query.search.trim() : "";
      const role = typeof req.query.role === "string" ? req.query.role : "";

      if (role && !ALLOWED_ROLES.includes(role)) {
        throw new HttpError(400, "Role tidak valid");
      }

      const where: any = {
        deleted_at: null,
        ...(req.query.active === "true" ? { is_active: true } : {}),
        ...(req.query.active === "false" ? { is_active: false } : {}),
        ...(role
          ? {
              user_roles_user_roles_user_idTousers: {
                some: { roles: { role_name: role } },
              },
            }
          : {}),
        ...(search
          ? {
              OR: [
                { full_name: { contains: search } },
                { email: { contains: search } },
                { phone: { contains: search } },
              ],
            }
          : {}),
      };

      const [rows, total] = await Promise.all([
        prisma.users.findMany({
          where,
          select: userSelect,
          orderBy: { created_at: "desc" },
          skip,
          take: limit,
        }),
        prisma.users.count({ where }),
      ]);

      res.status(200).json({
        success: true,
        message: "Daftar pengguna berhasil diambil",
        data: rows.map(shapeUser),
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

// GET /api/v1/users/:id   (admin / owner)
router.get(
  "/users/:id",
  verifyFirebaseToken,
  authorizeRoles("admin", "owner"),
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID pengguna tidak valid");

      const user = await prisma.users.findFirst({
        where: { id, deleted_at: null },
        select: userSelect,
      });

      if (!user) throw new HttpError(404, "Pengguna tidak ditemukan");

      res.status(200).json({
        success: true,
        message: "Pengguna berhasil diambil",
        data: shapeUser(user),
      });
    } catch (error) {
      next(error);
    }
  }
);

// PATCH /api/v1/users/:id/status   body: { is_active: boolean }   (owner)
router.patch(
  "/users/:id/status",
  verifyFirebaseToken,
  authorizeRoles("owner"),
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID pengguna tidak valid");
      const actorId = BigInt(req.user!.id);

      if (typeof req.body?.is_active !== "boolean") {
        throw new HttpError(400, "is_active harus berupa boolean");
      }

      if (id === actorId) {
        throw new HttpError(400, "Tidak dapat mengubah status akun sendiri");
      }

      const target = await prisma.users.findFirst({
        where: { id, deleted_at: null },
        select: { id: true, is_active: true },
      });

      if (!target) throw new HttpError(404, "Pengguna tidak ditemukan");

      await prisma.$transaction(async (tx) => {
        await tx.users.update({
          where: { id },
          data: { is_active: req.body.is_active, updated_at: new Date() },
        });

        await tx.activity_logs.create({
          data: {
            ...audit(req),
            action: "update",
            entity_type: "user",
            entity_id: id,
            old_values: { is_active: target.is_active },
            new_values: { is_active: req.body.is_active },
          },
        });
      });

      res.status(200).json({
        success: true,
        message: req.body.is_active
          ? "Akun berhasil diaktifkan"
          : "Akun berhasil dinonaktifkan",
      });
    } catch (error) {
      next(error);
    }
  }
);

// PUT /api/v1/users/:id/roles   body: { roles: ["admin"] }   (owner)
router.put(
  "/users/:id/roles",
  verifyFirebaseToken,
  authorizeRoles("owner"),
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID pengguna tidak valid");
      const actorId = BigInt(req.user!.id);
      const roles = req.body?.roles;

      if (
        !Array.isArray(roles) ||
        roles.length === 0 ||
        roles.some((r: unknown) => typeof r !== "string" || !ALLOWED_ROLES.includes(r))
      ) {
        throw new HttpError(
          400,
          `roles harus berupa array berisi: ${ALLOWED_ROLES.join(", ")}`
        );
      }

      const uniqueRoles: string[] = [...new Set<string>(roles)];

      if (id === actorId && !uniqueRoles.includes("owner")) {
        throw new HttpError(400, "Owner tidak dapat mencabut role owner dari akun sendiri");
      }

      const [target, roleRows] = await Promise.all([
        prisma.users.findFirst({
          where: { id, deleted_at: null },
          select: {
            id: true,
            user_roles_user_roles_user_idTousers: {
              select: { roles: { select: { role_name: true } } },
            },
          },
        }),
        prisma.roles.findMany({ where: { role_name: { in: uniqueRoles } } }),
      ]);

      if (!target) throw new HttpError(404, "Pengguna tidak ditemukan");

      if (roleRows.length !== uniqueRoles.length) {
        throw new HttpError(400, "Ada role yang belum tersedia di database");
      }

      const oldRoles = target.user_roles_user_roles_user_idTousers.map(
        (r) => r.roles.role_name
      );

      await prisma.$transaction(async (tx) => {
        await tx.user_roles.deleteMany({ where: { user_id: id } });

        await tx.user_roles.createMany({
          data: roleRows.map((r) => ({
            user_id: id,
            role_id: r.id,
            assigned_by: actorId,
          })),
        });

        await tx.activity_logs.create({
          data: {
            ...audit(req),
            action: "update",
            entity_type: "user_roles",
            entity_id: id,
            old_values: { roles: oldRoles },
            new_values: { roles: uniqueRoles },
          },
        });
      });

      res.status(200).json({
        success: true,
        message: "Role pengguna berhasil diperbarui",
        data: { id: id.toString(), roles: uniqueRoles },
      });
    } catch (error) {
      next(error);
    }
  }
);

// DELETE /api/v1/me   - hapus (soft delete) akun sendiri
router.delete(
  "/me",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const userId = BigInt(req.user!.id);

      if (req.user!.roles.includes("owner")) {
        throw new HttpError(
          400,
          "Akun owner tidak dapat dihapus sendiri. Alihkan role owner terlebih dahulu"
        );
      }

      await prisma.$transaction(async (tx) => {
        await tx.users.update({
          where: { id: userId },
          data: {
            is_active: false,
            deleted_at: new Date(),
            updated_at: new Date(),
          },
        });

        await tx.activity_logs.create({
          data: {
            ...audit(req),
            action: "delete",
            entity_type: "user",
            entity_id: userId,
            old_values: { is_active: true },
            new_values: { is_active: false, self_deleted: true },
          },
        });
      });

      res.status(200).json({
        success: true,
        message: "Akun berhasil dihapus",
      });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
