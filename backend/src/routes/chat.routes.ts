import { Router } from "express";
import type { Request, Response, NextFunction } from "express";
import { randomBytes } from "node:crypto";
import cloudinary from "../config/cloudinary.js";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  isStaff,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";
import upload, { hasValidImageSignature } from "../middlewares/upload.middleware.js";
import { rateLimit } from "../middlewares/rate-limit.middleware.js";
import { serializeBigInt, parseId, parsePagination, HttpError } from "../utils/serialize.js";

const router = Router();

const MAX_MESSAGE_LENGTH = 2000;

// Batas kirim pesan: 60 pesan / menit per IP
const sendLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  keyPrefix: "chat-send",
  message: "Terlalu banyak pesan dikirim, tunggu sebentar",
});

// ------------------------------------------
// Helper
// ------------------------------------------

const senderSelect = {
  id: true,
  full_name: true,
  profile_photo: true,
} as const;

const messageInclude = {
  message_attachments: true,
  users_messages_sender_idTousers: { select: senderSelect },
} as const;

function shapeMessage(m: any) {
  const { users_messages_sender_idTousers, message_attachments, ...rest } = m;
  const deleted = rest.deleted_at !== null;

  return serializeBigInt({
    ...rest,
    // Isi pesan yang sudah dihapus tidak dikirim lagi
    message_content: deleted ? null : rest.message_content,
    deletion_reason: undefined,
    deleted_by: undefined,
    sender: users_messages_sender_idTousers,
    attachments: deleted ? [] : message_attachments,
    is_deleted: deleted,
  });
}

function newConversationCode() {
  const d = new Date().toISOString().slice(0, 10).replace(/-/g, "");
  return `CHAT-${d}-${randomBytes(3).toString("hex").toUpperCase()}`;
}

// Hanya customer pemilik percakapan atau staff yang boleh mengakses
async function loadConversation(req: AuthenticatedRequest, id: bigint) {
  const conv = await prisma.conversations.findUnique({ where: { id } });

  if (!conv) throw new HttpError(404, "Percakapan tidak ditemukan");

  const me = BigInt(req.user!.id);

  if (!isStaff(req) && conv.created_by !== me) {
    throw new HttpError(403, "Anda tidak memiliki akses ke percakapan ini");
  }

  return conv;
}

// Hitung pesan belum dibaca untuk satu percakapan dari sudut pandang viewer
async function countUnread(
  conv: { id: bigint; created_by: bigint },
  viewerId: bigint,
  viewerIsCustomer: boolean
) {
  const participant = await prisma.conversation_participants.findUnique({
    where: {
      conversation_id_user_id: {
        conversation_id: conv.id,
        user_id: viewerId,
      },
    },
    select: { last_read_at: true },
  });

  return prisma.messages.count({
    where: {
      conversation_id: conv.id,
      deleted_at: null,
      // Customer: pesan dari staff. Staff: pesan dari customer pemilik percakapan.
      sender_id: viewerIsCustomer
        ? { not: conv.created_by }
        : conv.created_by,
      ...(participant?.last_read_at
        ? { sent_at: { gt: participant.last_read_at } }
        : {}),
    },
  });
}

async function markRead(conversationId: bigint, userId: bigint) {
  const now = new Date();
  await prisma.conversation_participants.upsert({
    where: {
      conversation_id_user_id: {
        conversation_id: conversationId,
        user_id: userId,
      },
    },
    create: {
      conversation_id: conversationId,
      user_id: userId,
      last_read_at: now,
    },
    update: { last_read_at: now, is_active: true },
  });
}

// Notifikasi in-app tanpa spam: tidak dibuat lagi bila masih ada yang belum dibaca
async function notifyNewMessage(
  conv: { id: bigint; created_by: bigint; conversation_code: string },
  senderId: bigint,
  senderName: string,
  preview: string
) {
  try {
    const senderIsCustomer = senderId === conv.created_by;

    let recipientIds: bigint[];

    if (senderIsCustomer) {
      const staff = await prisma.users.findMany({
        where: {
          is_active: true,
          deleted_at: null,
          id: { not: senderId },
          user_roles_user_roles_user_idTousers: {
            some: { roles: { role_name: { in: ["admin", "owner"] } } },
          },
        },
        select: { id: true },
      });
      recipientIds = staff.map((s) => s.id);
    } else {
      recipientIds = [conv.created_by];
    }

    if (recipientIds.length === 0) return;

    const alreadyUnread = await prisma.notifications.findMany({
      where: {
        user_id: { in: recipientIds },
        notification_type: "chat",
        reference_type: "conversation",
        reference_id: conv.id,
        is_read: false,
      },
      select: { user_id: true },
    });

    const skip = new Set(alreadyUnread.map((n) => n.user_id.toString()));
    const targets = recipientIds.filter((id) => !skip.has(id.toString()));

    if (targets.length === 0) return;

    await prisma.notifications.createMany({
      data: targets.map((userId) => ({
        user_id: userId,
        title: `Pesan baru dari ${senderName}`.slice(0, 200),
        message: preview.slice(0, 200),
        notification_type: "chat",
        reference_type: "conversation",
        reference_id: conv.id,
      })),
    });
  } catch (error) {
    console.error("CHAT NOTIFY ERROR:", error);
  }
}

function uploadChatImage(
  file: Express.Multer.File,
  conversationId: bigint
): Promise<string> {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder: `secondhand/chat/${conversationId}`, resource_type: "image" },
      (error, result) => {
        if (error || !result) return reject(error || new Error("Upload gagal"));
        resolve(result.secure_url);
      }
    );
    stream.end(file.buffer);
  });
}

const singleFile = (req: Request, res: Response, next: NextFunction) =>
  upload.single("file")(req, res, (err: unknown) => (err ? next(err) : next()));

// Simpan pesan + update last_message_at + tandai terbaca oleh pengirim
async function createMessage(
  conv: { id: bigint; created_by: bigint; conversation_code: string; archived_at: Date | null },
  req: AuthenticatedRequest,
  data: {
    type: "text" | "image";
    content: string | null;
    attachment?: { url: string; name: string | null; mime: string; size: number };
  }
) {
  if (conv.archived_at) {
    throw new HttpError(400, "Percakapan sudah diarsipkan");
  }

  const senderId = BigInt(req.user!.id);
  const now = new Date();

  const message = await prisma.$transaction(async (tx) => {
    const created = await tx.messages.create({
      data: {
        conversation_id: conv.id,
        sender_id: senderId,
        message_type: data.type,
        message_content: data.content,
        sent_at: now,
        ...(data.attachment
          ? {
              message_attachments: {
                create: {
                  file_url: data.attachment.url,
                  file_name: data.attachment.name,
                  file_type: data.attachment.mime,
                  file_size: BigInt(data.attachment.size),
                },
              },
            }
          : {}),
      },
      include: messageInclude,
    });

    await tx.conversations.update({
      where: { id: conv.id },
      data: { last_message_at: now, updated_at: now },
    });

    return created;
  });

  await markRead(conv.id, senderId);

  await notifyNewMessage(
    conv,
    senderId,
    req.user!.full_name || "Pengguna",
    data.type === "image" ? "📷 Foto" : data.content ?? ""
  );

  return message;
}

// ------------------------------------------
// POST /api/v1/chat/conversations
// Customer: ambil/buat percakapan aktif dengan showroom.
// Staff: kirim { customer_id } untuk memulai percakapan dengan customer.
// ------------------------------------------
router.post(
  "/chat/conversations",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const me = BigInt(req.user!.id);
      let customerId = me;

      if (isStaff(req)) {
        if (req.body?.customer_id === undefined) {
          throw new HttpError(400, "customer_id wajib diisi untuk staff");
        }

        customerId = parseId(req.body.customer_id, "customer_id tidak valid");

        const customer = await prisma.users.findFirst({
          where: { id: customerId, is_active: true, deleted_at: null },
          select: { id: true },
        });

        if (!customer) throw new HttpError(404, "Customer tidak ditemukan");
      }

      let conv = await prisma.conversations.findFirst({
        where: {
          created_by: customerId,
          conversation_type: "customer_admin",
          archived_at: null,
        },
        orderBy: { created_at: "desc" },
      });

      let created = false;

      if (!conv) {
        conv = await prisma.$transaction(async (tx) => {
          const c = await tx.conversations.create({
            data: {
              conversation_code: newConversationCode(),
              conversation_type: "customer_admin",
              created_by: customerId,
            },
          });

          await tx.conversation_participants.create({
            data: { conversation_id: c.id, user_id: customerId },
          });

          return c;
        });
        created = true;
      }

      res.status(created ? 201 : 200).json({
        success: true,
        message: created ? "Percakapan dibuat" : "Percakapan aktif ditemukan",
        data: serializeBigInt(conv),
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// GET /api/v1/chat/conversations?page=&limit=&archived=true
// ------------------------------------------
router.get(
  "/chat/conversations",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const me = BigInt(req.user!.id);
      const staff = isStaff(req);
      const { page, limit, skip } = parsePagination(req.query, 20, 50);
      const archived = req.query.archived === "true";

      const where = {
        conversation_type: "customer_admin" as const,
        archived_at: archived ? { not: null } : null,
        // Pesan pertama belum ada = percakapan kosong, staff tidak perlu melihatnya
        ...(staff ? { last_message_at: { not: null } } : { created_by: me }),
      };

      const [rows, total] = await Promise.all([
        prisma.conversations.findMany({
          where,
          orderBy: [{ last_message_at: "desc" }, { created_at: "desc" }],
          skip,
          take: limit,
          include: {
            users: { select: senderSelect },
            messages: {
              orderBy: { sent_at: "desc" },
              take: 1,
              include: { message_attachments: true },
            },
          },
        }),
        prisma.conversations.count({ where }),
      ]);

      const data = await Promise.all(
        rows.map(async (c) => {
          const { users, messages, ...rest } = c;
          const unread = await countUnread(c, me, !staff);
          const last = messages[0];

          return serializeBigInt({
            ...rest,
            customer: users,
            unread_count: unread,
            last_message: last
              ? {
                  id: last.id,
                  sender_id: last.sender_id,
                  message_type: last.message_type,
                  message_content:
                    last.deleted_at !== null ? null : last.message_content,
                  sent_at: last.sent_at,
                  is_deleted: last.deleted_at !== null,
                }
              : null,
          });
        })
      );

      res.status(200).json({
        success: true,
        message: "Percakapan berhasil diambil",
        data,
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

// ------------------------------------------
// GET /api/v1/chat/unread-count   -> badge total
// ------------------------------------------
router.get(
  "/chat/unread-count",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const me = BigInt(req.user!.id);
      const staff = isStaff(req);

      const convs = await prisma.conversations.findMany({
        where: {
          conversation_type: "customer_admin",
          archived_at: null,
          ...(staff ? { last_message_at: { not: null } } : { created_by: me }),
        },
        orderBy: { last_message_at: "desc" },
        take: 100,
        select: { id: true, created_by: true },
      });

      const counts = await Promise.all(
        convs.map((c) => countUnread(c, me, !staff))
      );

      res.status(200).json({
        success: true,
        data: {
          unread_count: counts.reduce((a, b) => a + b, 0),
          unread_conversations: counts.filter((n) => n > 0).length,
        },
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// GET /api/v1/chat/conversations/:id/messages
//   ?limit=30            -> pesan terbaru
//   ?before_id=123       -> halaman lebih lama (scroll ke atas)
//   ?after_id=123        -> hanya pesan baru (dipakai untuk polling)
// Hasil selalu urut dari lama ke baru.
// ------------------------------------------
router.get(
  "/chat/conversations/:id/messages",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID percakapan tidak valid");
      const conv = await loadConversation(req, id);
      const { limit } = parsePagination(req.query, 30, 100);

      const beforeId =
        req.query.before_id !== undefined
          ? parseId(req.query.before_id, "before_id tidak valid")
          : null;
      const afterId =
        req.query.after_id !== undefined
          ? parseId(req.query.after_id, "after_id tidak valid")
          : null;

      let rows;

      if (afterId !== null) {
        rows = await prisma.messages.findMany({
          where: { conversation_id: conv.id, id: { gt: afterId } },
          orderBy: { id: "asc" },
          take: limit,
          include: messageInclude,
        });
      } else {
        rows = (
          await prisma.messages.findMany({
            where: {
              conversation_id: conv.id,
              ...(beforeId !== null ? { id: { lt: beforeId } } : {}),
            },
            orderBy: { id: "desc" },
            take: limit,
            include: messageInclude,
          })
        ).reverse();
      }

      res.status(200).json({
        success: true,
        message: "Pesan berhasil diambil",
        data: rows.map(shapeMessage),
        has_more: afterId === null ? rows.length === limit : undefined,
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// POST /api/v1/chat/conversations/:id/messages   body: { message_content }
// ------------------------------------------
router.post(
  "/chat/conversations/:id/messages",
  verifyFirebaseToken,
  sendLimiter,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID percakapan tidak valid");
      const conv = await loadConversation(req, id);

      const content = req.body?.message_content;

      if (typeof content !== "string" || content.trim().length === 0) {
        throw new HttpError(400, "Isi pesan wajib diisi");
      }

      if (content.trim().length > MAX_MESSAGE_LENGTH) {
        throw new HttpError(400, `Pesan maksimal ${MAX_MESSAGE_LENGTH} karakter`);
      }

      const message = await createMessage(conv, req, {
        type: "text",
        content: content.trim(),
      });

      res.status(201).json({
        success: true,
        message: "Pesan terkirim",
        data: shapeMessage(message),
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// POST /api/v1/chat/conversations/:id/messages/image
// multipart: file (gambar), caption (opsional)
// ------------------------------------------
router.post(
  "/chat/conversations/:id/messages/image",
  verifyFirebaseToken,
  sendLimiter,
  singleFile,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID percakapan tidak valid");
      const conv = await loadConversation(req, id);

      const file = req.file;

      if (!file) throw new HttpError(400, "File wajib diunggah pada field 'file'");

      if (!hasValidImageSignature(file)) {
        throw new HttpError(400, "Isi file tidak sesuai dengan format gambar yang diizinkan");
      }

      const caption =
        typeof req.body?.caption === "string" ? req.body.caption.trim() : "";

      if (caption.length > MAX_MESSAGE_LENGTH) {
        throw new HttpError(400, `Caption maksimal ${MAX_MESSAGE_LENGTH} karakter`);
      }

      if (conv.archived_at) {
        throw new HttpError(400, "Percakapan sudah diarsipkan");
      }

      const url = await uploadChatImage(file, conv.id);

      const message = await createMessage(conv, req, {
        type: "image",
        content: caption || null,
        attachment: {
          url,
          name: (file.originalname || "").slice(0, 255) || null,
          mime: file.mimetype,
          size: file.size,
        },
      });

      res.status(201).json({
        success: true,
        message: "Gambar terkirim",
        data: shapeMessage(message),
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// PATCH /api/v1/chat/conversations/:id/read
// ------------------------------------------
router.patch(
  "/chat/conversations/:id/read",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID percakapan tidak valid");
      const conv = await loadConversation(req, id);

      await markRead(conv.id, BigInt(req.user!.id));

      // Notifikasi chat untuk percakapan ini ikut ditandai dibaca
      await prisma.notifications.updateMany({
        where: {
          user_id: BigInt(req.user!.id),
          notification_type: "chat",
          reference_type: "conversation",
          reference_id: conv.id,
          is_read: false,
        },
        data: { is_read: true, read_at: new Date() },
      });

      res.status(200).json({
        success: true,
        message: "Percakapan ditandai sudah dibaca",
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// PATCH /api/v1/chat/conversations/:id/archive   body: { archived: boolean }  (staff)
// ------------------------------------------
router.patch(
  "/chat/conversations/:id/archive",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      if (!isStaff(req)) {
        throw new HttpError(403, "Hanya admin atau owner yang dapat mengarsipkan percakapan");
      }

      const id = parseId(req.params.id, "ID percakapan tidak valid");
      const conv = await loadConversation(req, id);

      if (typeof req.body?.archived !== "boolean") {
        throw new HttpError(400, "archived harus berupa boolean");
      }

      // Tidak boleh ada dua percakapan aktif untuk customer yang sama
      if (!req.body.archived && conv.archived_at) {
        const active = await prisma.conversations.findFirst({
          where: {
            created_by: conv.created_by,
            conversation_type: conv.conversation_type,
            archived_at: null,
          },
          select: { id: true },
        });

        if (active) {
          throw new HttpError(400, "Customer ini sudah memiliki percakapan aktif lain");
        }
      }

      await prisma.conversations.update({
        where: { id: conv.id },
        data: {
          archived_at: req.body.archived ? new Date() : null,
          updated_at: new Date(),
        },
      });

      res.status(200).json({
        success: true,
        message: req.body.archived
          ? "Percakapan diarsipkan"
          : "Percakapan diaktifkan kembali",
      });
    } catch (error) {
      next(error);
    }
  }
);

// ------------------------------------------
// DELETE /api/v1/chat/messages/:id   (pengirim atau staff) - soft delete
// ------------------------------------------
router.delete(
  "/chat/messages/:id",
  verifyFirebaseToken,
  async (req: AuthenticatedRequest, res, next) => {
    try {
      const id = parseId(req.params.id, "ID pesan tidak valid");
      const me = BigInt(req.user!.id);

      const message = await prisma.messages.findUnique({ where: { id } });

      if (!message || message.deleted_at !== null) {
        throw new HttpError(404, "Pesan tidak ditemukan");
      }

      await loadConversation(req, message.conversation_id);

      if (!isStaff(req) && message.sender_id !== me) {
        throw new HttpError(403, "Anda hanya dapat menghapus pesan sendiri");
      }

      const reason =
        typeof req.body?.reason === "string"
          ? req.body.reason.trim().slice(0, 255) || null
          : null;

      await prisma.messages.update({
        where: { id },
        data: { deleted_at: new Date(), deleted_by: me, deletion_reason: reason },
      });

      res.status(200).json({ success: true, message: "Pesan dihapus" });
    } catch (error) {
      next(error);
    }
  }
);

export default router;
