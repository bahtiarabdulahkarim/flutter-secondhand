// src/middlewares/auth.middleware.ts
import { firebaseAuth } from "../config/firebase.js";
import { prisma } from "../config/database.js";
import type { Request, Response, NextFunction } from "express";

/**
 * Request type extended with optional user information.
 * - `user` holds the DB‑linked user (used by routes that need roles).
 * - `firebaseUser` holds the raw decoded Firebase token payload (used by routes
 *   that only need the token, e.g., `/auth/sync`).
 */
export interface AuthenticatedRequest extends Request {
  user?: {
    uid: string;
    id: string;
    email: string;
    full_name: string;
    roles: string[];
  };
  firebaseUser?: {
    uid: string;
    email?: string;
    email_verified?: boolean;
    full_name?: string;
    // Preserve any custom claims that may be added in Firebase
    [key: string]: unknown;
  };
}

/** --------------------------------------------------------------- */
// Full verification – checks token, loads user from DB, attaches roles.
export async function verifyFirebaseToken(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak ditemukan",
      });
    }

    const token = authHeader.split(" ")[1];
    if (!token) {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak valid",
      });
    }

    // 1. Verify Firebase ID Token
    let decodedToken;
    try {
      decodedToken = await firebaseAuth.verifyIdToken(token);
    } catch {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak valid atau kedaluwarsa",
      });
    }

    // 2. Fetch user from DB by Firebase UID
    const dbUser = await prisma.users.findUnique({
      where: { firebase_uid: decodedToken.uid },
      include: {
        user_roles_user_roles_user_idTousers: {
          include: { roles: true },
        },
      },
    });

    if (!dbUser) {
      return res.status(403).json({
        success: false,
        message: "Akun Firebase belum terhubung dengan akun SecondHand",
      });
    }

    // 3. Check account status
    if (!dbUser.is_active || dbUser.deleted_at !== null) {
      return res.status(403).json({
        success: false,
        message: "Akun tidak aktif atau telah dihapus",
      });
    }

    // 4. Extract role names
    const roles = dbUser.user_roles_user_roles_user_idTousers.map(
      (item) => item.roles.role_name
    );

    // 5. Attach data to request for downstream handlers
    req.user = {
      uid: decodedToken.uid,
      id: dbUser.id.toString(),
      email: dbUser.email,
      full_name: dbUser.full_name,
      roles,
    };

    next();
  } catch (error) {
    console.error("AUTH MIDDLEWARE ERROR:", error);
    return res.status(500).json({
      success: false,
      message: "Terjadi kesalahan saat memverifikasi akun",
    });
  }
}

/** --------------------------------------------------------------- */
// Token‑only verification – validates the JWT and exposes the raw payload.
export async function verifyFirebaseTokenOnly(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak ditemukan",
      });
    }

    const token = authHeader.split(" ")[1];
    if (!token) {
      return res.status(401).json({
        success: false,
        message: "Token autentikasi tidak valid",
      });
    }

    const decoded = await firebaseAuth.verifyIdToken(token);

    // Attach the decoded token (raw Firebase payload) to the request.
    req.firebaseUser = {
      ...decoded,
      uid: decoded.uid,
      email: decoded.email,
      email_verified: decoded.email_verified,
      full_name: decoded.name,
    };

    next();
  } catch (error) {
    console.error("AUTH ONLY MIDDLEWARE ERROR:", error);
    return res.status(401).json({
      success: false,
      message: "Token autentikasi tidak valid atau kedaluwarsa",
    });
  }
}

/** --------------------------------------------------------------- */
// Role‑based access control
export function authorizeRoles(...allowedRoles: string[]) {
  return (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Pengguna belum terautentikasi",
      });
    }
    const hasRole = req.user.roles.some((role) => allowedRoles.includes(role));
    if (!hasRole) {
      return res.status(403).json({
        success: false,
        message: "Kamu tidak memiliki izin untuk mengakses resource ini",
      });
    }
    next();
  };
}

/** --------------------------------------------------------------- */
// Optional token – attaches user if token is valid, otherwise continues as public.
export async function optionalFirebaseToken(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return next();
  }
  try {
    const token = authHeader.split(" ")[1];
    if (!token) return next();
    const decoded = await firebaseAuth.verifyIdToken(token);
    const dbUser = await prisma.users.findUnique({
      where: { firebase_uid: decoded.uid },
      include: {
        user_roles_user_roles_user_idTousers: { include: { roles: true } },
      },
    });
    if (dbUser && dbUser.is_active && dbUser.deleted_at === null) {
      req.user = {
        uid: decoded.uid,
        id: dbUser.id.toString(),
        email: dbUser.email,
        full_name: dbUser.full_name,
        roles: dbUser.user_roles_user_roles_user_idTousers.map((i) => i.roles.role_name),
      };
    }
  } catch {
    // ignore – treat as unauthenticated
  }
  next();
}

/** --------------------------------------------------------------- */
export function isStaff(req: AuthenticatedRequest): boolean {
  return (
    req.user?.roles.some((r) => r === "admin" || r === "owner") === true
  );
}
