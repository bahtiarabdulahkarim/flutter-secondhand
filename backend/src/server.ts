import "dotenv/config";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { prisma } from "./config/database.js";
import "./config/firebase.js";
import vehicleRoutes from "./routes/vehicle.routes.js";
import catalogRoutes from "./routes/catalog.routes.js";
import vehicleImageRoutes from "./routes/vehicle-image.routes.js";
import vehicleCostRoutes from "./routes/vehicle-cost.routes.js";
import transactionRoutes from "./routes/transaction.routes.js";
import profitRoutes from "./routes/profit.routes.js";
import testDriveRoutes from "./routes/test-drive.routes.js";
import authRoutes from "./routes/auth.routes.js";
import activityRoutes from "./routes/activity.routes.js";
import notificationRoutes from "./routes/notification.routes.js";
import addressRoutes from "./routes/address.routes.js";
import showroomRoutes from "./routes/showroom.routes.js";
import userAdminRoutes from "./routes/user-admin.routes.js";
import wishlistRoutes from "./routes/wishlist.routes.js";
import chatRoutes from "./routes/chat.routes.js";
import transactionUploadRoutes from "./routes/transaction-upload.routes.js";
import {
  verifyFirebaseToken,
  authorizeRoles,
  type AuthenticatedRequest,
} from "./middlewares/auth.middleware.js";
import {
  globalLimiter,
  strictLimiter,
} from "./middlewares/rate-limit.middleware.js";
import {
  notFoundHandler,
  errorHandler,
} from "./middlewares/error.middleware.js";

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const isProduction = process.env.NODE_ENV === "production";

// Wajib jika di belakang reverse proxy (Nginx, Railway, Render, dll.) agar req.ip benar
if (process.env.TRUST_PROXY) {
  app.set("trust proxy", Number(process.env.TRUST_PROXY) || process.env.TRUST_PROXY);
}

app.disable("x-powered-by");

// CORS: izinkan domain Vercel, localhost port apa pun, serta tambahan dari env CORS_ORIGINS
const envOrigins = (process.env.CORS_ORIGINS ?? "")
  .split(",")
  .map((o) => o.trim().replace(/\/$/, ""))
  .filter(Boolean);

const allowedOrigins = [
  "https://flutter-secondhand.vercel.app",
  ...envOrigins,
];

app.use(
  cors({
    origin: (origin, callback) => {
      if (
        !origin ||
        origin.startsWith("http://localhost:") ||
        origin.startsWith("http://127.0.0.1:") ||
        origin.endsWith(".vercel.app") ||
        allowedOrigins.includes(origin)
      ) {
        callback(null, true);
      } else {
        callback(new Error(`Origin ${origin} tidak diizinkan oleh CORS`));
      }
    },
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization"],
    credentials: true,
  })
);

app.use(helmet());
app.use(express.json({ limit: "1mb" }));
app.use("/api/v1", globalLimiter);

// Endpoint sensitif dibatasi lebih ketat
app.use("/api/v1/auth", strictLimiter);

// Routes
app.use("/api/v1", authRoutes);
app.use("/api/v1/vehicles", vehicleRoutes);
app.use("/api/v1", catalogRoutes);
app.use("/api/v1", vehicleImageRoutes);
app.use("/api/v1", vehicleCostRoutes);
app.use("/api/v1", transactionRoutes);
app.use("/api/v1", profitRoutes);
app.use("/api/v1", testDriveRoutes);
app.use("/api/v1", activityRoutes);
app.use("/api/v1", notificationRoutes);
app.use("/api/v1", addressRoutes);
app.use("/api/v1", showroomRoutes);
app.use("/api/v1", userAdminRoutes);
app.use("/api/v1", wishlistRoutes);
app.use("/api/v1", chatRoutes);
app.use("/api/v1", transactionUploadRoutes);

// Health check
app.get("/api/v1/health", (_req, res) => {
  res.status(200).json({
    success: true,
    message: "Backend SecondHand berhasil berjalan!",
    data: { status: "OK" },
  });
});

app.get(
  "/api/v1/db-health",
  verifyFirebaseToken,
  authorizeRoles("admin", "owner"),
  async (_req, res) => {
    try {
      await prisma.$queryRaw`SELECT 1`;

      res.status(200).json({
        success: true,
        message: "Koneksi database SecondHand berhasil!",
      });
    } catch (error) {
      console.error("Database error:", error);

      res.status(500).json({
        success: false,
        message: "Koneksi database gagal!",
      });
    }
  }
);

// Route uji autentikasi: hanya aktif saat development
if (!isProduction) {
  app.get("/api/v1/auth-test", verifyFirebaseToken, (req, res) => {
    res.status(200).json({
      success: true,
      message: "Autentikasi Firebase berhasil!",
      user: (req as AuthenticatedRequest).user,
    });
  });

  app.get(
    "/api/v1/auth-test/admin",
    verifyFirebaseToken,
    authorizeRoles("admin", "owner"),
    (req, res) => {
      res.status(200).json({
        success: true,
        message: "Akses Admin berhasil!",
        user: (req as AuthenticatedRequest).user,
      });
    }
  );
}

// Harus paling akhir
app.use(notFoundHandler);
app.use(errorHandler);

const server = app.listen(PORT, "0.0.0.0", () => {
  console.log(`SecondHand Backend berjalan di port ${PORT}`);
  console.log(`http://localhost:${PORT}/api/v1/health`);
});

// Shutdown rapi agar koneksi DB tidak menggantung
async function shutdown(signal: string) {
  console.log(`${signal} diterima, menutup server...`);
  server.close(async () => {
    await prisma.$disconnect();
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on("SIGINT", () => void shutdown("SIGINT"));
process.on("SIGTERM", () => void shutdown("SIGTERM"));