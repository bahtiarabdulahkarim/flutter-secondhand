import { Router } from "express";
import type { Request, Response, NextFunction } from "express";
import cloudinary from "../config/cloudinary.js";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  isStaff,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import upload, { hasValidImageSignature } from "../middlewares/upload.middleware.js";
import { strictLimiter } from "../middlewares/rate-limit.middleware.js";
import { serializeBigInt, parseId, HttpError } from "../utils/serialize.js";
import { notifyStaff } from "../utils/notify.js";

const router = Router();

const DOCUMENT_TYPES = ["ktp", "kk", "npwp", "bpkb", "stnk", "payment_proof", "other"];

// Prefix penanda bahwa file disimpan sebagai authenticated (privat) di Cloudinary
const PRIVATE_PREFIX = "cld-auth:";

// ------------------------------------------
// Helper
// ------------------------------------------

function uploadBuffer(
  file: Express.Multer.File,
  folder: string,
  priv: boolean
): Promise<{ url: string; public_id: string; format: string }> {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        folder,
        resource_type: "image",
        ...(priv ? { type: "authenticated" } : {}),
      },
      (error, result) => {
        if (error || !result) return reject(error || new Error("Upload gagal"));
        resolve({
          url: result.secure_url,
          public_id: result.public_id,
          format: result.format,
        });
      }
    );
    stream.end(file.buffer);
  });
}

// URL bertanda tangan untuk dokumen privat
function signedUrl(stored: string): string {
  if (!stored.startsWith(PRIVATE_PREFIX)) return stored;

  const raw = stored.slice(PRIVATE_PREFIX.length);
  const dot = raw.lastIndexOf(".");
  const publicId = dot > 0 ? raw.slice(0, dot) : raw;
  const format = dot > 0 ? raw.slice(dot + 1) : undefined;

  return cloudinary.url(publicId, {
    type: "authenticated",
    resource_type: "image",
    sign_url: true,
    secure: true,
    ...(format ? { format } : {}),
  });
}

// Pastikan user boleh mengakses transaksi: pemilik (customer) atau staff
async function loadAccessibleTransaction(
  req: AuthenticatedRequest,
  transactionId: bigint
) {
  const trx = await prisma.transactions.findUnique({
    where: { id: transactionId },
    select: {
      id: true,
      customer_id: true,
      transaction_code: true,
      status: true,
    },
  });

  if (!trx) throw new HttpError(404, "Transaksi tidak ditemukan");

  if (!isStaff(req) && trx.customer_id !== BigInt(req.user!.id)) {
    throw new HttpError(403, "Anda tidak memiliki akses ke transaksi ini");
  }

  return trx;
}

function validateImage(file: Express.Multer.File | undefined) {
  if (!file) throw new HttpError(400, "File wajib diunggah pada field 'file'");
  if (!hasValidImageSignature(file)) {
    throw new HttpError(400, "Isi file tidak sesuai dengan format gambar yang diizinkan");
  }
}

// Bungkus upload.single agar error multer diteruskan ke global error handler
const singleFile = (req: Request, res: Response, next: NextFunction) =>
  upload.single("file")(req, res, (err: unknown) => (err ? next(err) : next()));

// ------------------------------------------
// POST /api/v1/transactions/:id/payment-proof
// Upload bukti pembayaran -> kembalikan URL untuk dikirim ke POST /payments (proof_url)
// ------------------------------------------
router.post(
  "/transactions/:id/payment-proof",
  verifyFirebaseToken,
  strictLimiter,
  singleFile,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const transactionId = parseId(req.params.id, "ID transaksi tidak valid");
      const trx = await loadAccessibleTransaction(req, transactionId);

      if (trx.status === "cancelled" || trx.status === "completed") {
        throw new HttpError(400, "Transaksi sudah ditutup, tidak bisa upload bukti pembayaran");
      }

      validateImage(req.file);

      const uploaded = await uploadBuffer(
        req.file!,
        `secondhand/payments/${transactionId}`,
        false
      );

      res.status(201).json({
        success: true,
        message: "Bukti pembayaran berhasil diunggah",
        data: { proof_url: uploaded.url },
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// POST /api/v1/transactions/:id/documents   (multipart: file, document_type)
// ------------------------------------------
router.post(
  "/transactions/:id/documents",
  verifyFirebaseToken,
  strictLimiter,
  singleFile,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const transactionId = parseId(req.params.id, "ID transaksi tidak valid");
      const actorId = BigInt(req.user!.id);
      const trx = await loadAccessibleTransaction(req, transactionId);

      const documentType = req.body?.document_type;
      if (typeof documentType !== "string" || !DOCUMENT_TYPES.includes(documentType)) {
        throw new HttpError(
          400,
          `document_type harus salah satu dari: ${DOCUMENT_TYPES.join(", ")}`
        );
      }

      validateImage(req.file);

      const count = await prisma.transaction_documents.count({
        where: { transaction_id: transactionId },
      });
      if (count >= 20) {
        throw new HttpError(400, "Maksimal 20 dokumen per transaksi");
      }

      // Dokumen identitas disimpan privat (authenticated)
      const uploaded = await uploadBuffer(
        req.file!,
        `secondhand/documents/${transactionId}`,
        true
      );

      const stored = `${PRIVATE_PREFIX}${uploaded.public_id}.${uploaded.format}`;

      const doc = await prisma.$transaction(async (tx) => {
        const created = await tx.transaction_documents.create({
          data: {
            transaction_id: transactionId,
            document_type: documentType,
            file_url: stored,
            original_filename: (req.file!.originalname || "").slice(0, 255) || null,
            uploaded_by: actorId,
          },
        });

        await tx.activity_logs.create({
          data: {
            ip_address: req.ip || null,
            user_agent: req.get("user-agent") || null,
            user_id: actorId,
            action: "create",
            entity_type: "transaction_document",
            entity_id: created.id,
            new_values: {
              transaction_id: transactionId.toString(),
              document_type: documentType,
            },
          },
        });

        return created;
      });

      if (!isStaff(req)) {
        await notifyStaff(
          {
            title: "Dokumen transaksi diunggah",
            message: `Dokumen ${documentType.toUpperCase()} baru untuk transaksi ${trx.transaction_code}.`,
            type: "transaction",
            referenceType: "transaction",
            referenceId: transactionId,
          },
          actorId
        );
      }

      res.status(201).json({
        success: true,
        message: "Dokumen berhasil diunggah",
        data: serializeBigInt({ ...doc, file_url: signedUrl(doc.file_url) }),
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// GET /api/v1/transactions/:id/documents
// ------------------------------------------
router.get(
  "/transactions/:id/documents",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const transactionId = parseId(req.params.id, "ID transaksi tidak valid");
      await loadAccessibleTransaction(req, transactionId);

      const docs = await prisma.transaction_documents.findMany({
        where: { transaction_id: transactionId },
        orderBy: { created_at: "desc" },
      });

      res.status(200).json({
        success: true,
        message: "Dokumen berhasil diambil",
        data: serializeBigInt(
          docs.map((d) => ({ ...d, file_url: signedUrl(d.file_url) }))
        ),
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// DELETE /api/v1/transactions/:id/documents/:docId  (staff atau pengunggah)
// ------------------------------------------
router.delete(
  "/transactions/:id/documents/:docId",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const transactionId = parseId(req.params.id, "ID transaksi tidak valid");
      const docId = parseId(req.params.docId, "ID dokumen tidak valid");
      const actorId = BigInt(req.user!.id);

      await loadAccessibleTransaction(req, transactionId);

      const doc = await prisma.transaction_documents.findFirst({
        where: { id: docId, transaction_id: transactionId },
      });

      if (!doc) throw new HttpError(404, "Dokumen tidak ditemukan");

      if (!isStaff(req) && doc.uploaded_by !== actorId) {
        throw new HttpError(403, "Hanya pengunggah atau admin yang dapat menghapus dokumen");
      }

      await prisma.$transaction(async (tx) => {
        await tx.transaction_documents.delete({ where: { id: docId } });

        await tx.activity_logs.create({
          data: {
            ip_address: req.ip || null,
            user_agent: req.get("user-agent") || null,
            user_id: actorId,
            action: "delete",
            entity_type: "transaction_document",
            entity_id: docId,
            old_values: { document_type: doc.document_type },
          },
        });
      });

      // Hapus file di Cloudinary (best effort)
      if (doc.file_url.startsWith(PRIVATE_PREFIX)) {
        const raw = doc.file_url.slice(PRIVATE_PREFIX.length);
        const dot = raw.lastIndexOf(".");
        const publicId = dot > 0 ? raw.slice(0, dot) : raw;
        try {
          await cloudinary.uploader.destroy(publicId, {
            resource_type: "image",
            type: "authenticated",
          });
        } catch (error) {
          console.error("CLOUDINARY DELETE ERROR:", error);
        }
      }

      res.status(200).json({ success: true, message: "Dokumen dihapus" });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
