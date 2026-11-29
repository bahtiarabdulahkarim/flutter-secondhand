import type { Request, Response, NextFunction } from "express";
import multer from "multer";
import { HttpError } from "../utils/serialize.js";

export function notFoundHandler(req: Request, res: Response) {
  res.status(404).json({
    success: false,
    message: `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan`,
  });
}

// Global error handler (harus dipasang paling akhir)
export function errorHandler(
  err: any,
  _req: Request,
  res: Response,
  _next: NextFunction
) {
  if (res.headersSent) return;

  if (err instanceof HttpError) {
    return res.status(err.status).json({ success: false, message: err.message });
  }

  if (err instanceof multer.MulterError) {
    const message =
      err.code === "LIMIT_FILE_SIZE"
        ? "Ukuran file maksimal 5 MB"
        : err.code === "LIMIT_FILE_COUNT"
        ? "Jumlah file melebihi batas"
        : "Upload file gagal";
    return res.status(400).json({ success: false, message });
  }

  // Body JSON rusak / terlalu besar
  if (err?.type === "entity.parse.failed") {
    return res
      .status(400)
      .json({ success: false, message: "Format JSON tidak valid" });
  }

  if (err?.type === "entity.too.large") {
    return res
      .status(413)
      .json({ success: false, message: "Ukuran request terlalu besar" });
  }

  // Error dari fileFilter multer & validasi sederhana
  if (err?.message?.startsWith?.("Format gambar")) {
    return res.status(400).json({ success: false, message: err.message });
  }

  // Error Prisma yang umum: tampilkan petunjuk agar mudah didiagnosis
  if (err?.code === "P2021" || err?.code === "P2022") {
    console.error("DATABASE SCHEMA ERROR:", err?.meta ?? err?.message);

    return res.status(500).json({
      success: false,
      message:
        process.env.NODE_ENV === "production"
          ? "Terjadi kesalahan pada server"
          : "Tabel/kolom database belum ada. Jalankan SQL migrasi terbaru (mis. tabel wishlists).",
    });
  }

  if (err?.code === "P2002") {
    return res
      .status(409)
      .json({ success: false, message: "Data sudah ada (duplikat)" });
  }

  console.error("UNHANDLED ERROR:", err);

  res.status(500).json({
    success: false,
    message: "Terjadi kesalahan pada server",
  });
}
