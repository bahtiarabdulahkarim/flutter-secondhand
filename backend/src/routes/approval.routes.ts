import { Router } from "express";
import { prisma } from "../config/database.js";
import {
  verifyFirebaseToken,
  authorizeRoles,
  type AuthenticatedRequest,
} from "../middlewares/auth.middleware.js";

const router = Router();

// ==========================================
// HELPER
// ==========================================

function serialize(value: any): any {
  if (typeof value === "bigint") {
    return value.toString();
  }

  if (value instanceof Date) {
    return value.toISOString();
  }

  if (
    value !== null &&
    typeof value === "object" &&
    value.constructor?.name === "Decimal"
  ) {
    return value.toString();
  }

  if (Array.isArray(value)) {
    return value.map(serialize);
  }

  if (value !== null && typeof value === "object") {
    const result: any = {};

    for (const key of Object.keys(value)) {
      result[key] = serialize(value[key]);
    }

    return result;
  }

  return value;
}

function parseId(
  value: string | string[] | undefined
): bigint | null {
  if (typeof value !== "string") {
    return null;
  }

  if (!/^[1-9]\d*$/.test(value)) {
    return null;
  }

  try {
    return BigInt(value);
  } catch {
    return null;
  }
}

function getUserId(req: AuthenticatedRequest): bigint {
  return BigInt(req.user!.id);
}

// ==========================================
// NOTIFIKASI OWNER
// ==========================================

async function notifyOwners(
  title: string,
  message: string,
  approvalId: bigint
) {
  const owners = await prisma.users.findMany({
    where: {
      is_active: true,
      deleted_at: null,
      user_roles_user_roles_user_idTousers: {
        some: {
          roles: {
            role_name: "owner",
          },
        },
      },
    },
    select: {
      id: true,
    },
  });

  if (owners.length === 0) return;

  await prisma.notifications.createMany({
    data: owners.map((owner) => ({
      user_id: owner.id,
      title,
      message,
      notification_type: "approval",
      reference_type: "approval",
      reference_id: approvalId,
    })),
  });
}

// ==========================================
// 1. ADMIN MENGAJUKAN VERIFIKASI PEMBAYARAN
// POST /api/v1/approvals/payment-verification/:paymentId
// ==========================================

router.post(
  "/approvals/payment-verification/:paymentId",
  verifyFirebaseToken,
  authorizeRoles("admin"),
  async (req: AuthenticatedRequest, res) => {
    try {
      const paymentId = parseId(req.params.paymentId);

      if (!paymentId) {
        return res.status(400).json({
          success: false,
          message: "ID pembayaran tidak valid",
        });
      }

      const payment = await prisma.transaction_payments.findUnique({
        where: {
          id: paymentId,
        },
        include: {
          transactions: true,
        },
      });

      if (!payment) {
        return res.status(404).json({
          success: false,
          message: "Data pembayaran tidak ditemukan",
        });
      }

      if (payment.payment_status !== "pending") {
        return res.status(400).json({
          success: false,
          message: "Pembayaran tidak berstatus pending",
        });
      }

      if (
        payment.transactions.status === "completed" ||
        payment.transactions.status === "cancelled"
      ) {
        return res.status(400).json({
          success: false,
          message: "Transaksi sudah tidak dapat diproses",
        });
      }

      const existingApproval = await prisma.approvals.findFirst({
        where: {
          action_type: "verify_payment",
          entity_type: "transaction_payment",
          entity_id: paymentId,
          status: "pending",
        },
      });

      if (existingApproval) {
        return res.status(409).json({
          success: false,
          message: "Pengajuan verifikasi pembayaran masih menunggu Owner",
        });
      }

      const reason =
        typeof req.body.reason === "string"
          ? req.body.reason.trim()
          : null;

      const approval = await prisma.approvals.create({
        data: {
          requested_by: getUserId(req),
          action_type: "verify_payment",
          entity_type: "transaction_payment",
          entity_id: paymentId,
          request_data: {
            payment_id: paymentId.toString(),
            transaction_id: payment.transaction_id.toString(),
          } as any,
          reason,
        },
      });

      await notifyOwners(
        "Pengajuan Verifikasi Pembayaran",
        `Admin mengajukan verifikasi pembayaran untuk transaksi ${payment.transactions.transaction_code}.`,
        approval.id
      );

      return res.status(201).json({
        success: true,
        message: "Pengajuan verifikasi pembayaran berhasil dikirim kepada Owner",
        data: serialize(approval),
      });
    } catch (error) {
      console.error("CREATE PAYMENT APPROVAL ERROR:", error);

      return res.status(500).json({
        success: false,
        message: "Gagal mengajukan verifikasi pembayaran",
      });
    }
  }
);

// ==========================================
// 2. ADMIN MENGAJUKAN PEMBATALAN TRANSAKSI
// POST /api/v1/approvals/cancel-transaction/:transactionId
// ==========================================

router.post(
  "/approvals/cancel-transaction/:transactionId",
  verifyFirebaseToken,
  authorizeRoles("admin"),
  async (req: AuthenticatedRequest, res) => {
    try {
      const transactionId = parseId(req.params.transactionId);

      if (!transactionId) {
        return res.status(400).json({
          success: false,
          message: "ID transaksi tidak valid",
        });
      }

      const transaction = await prisma.transactions.findUnique({
        where: {
          id: transactionId,
        },
      });

      if (!transaction) {
        return res.status(404).json({
          success: false,
          message: "Transaksi tidak ditemukan",
        });
      }

      if (
        transaction.status === "completed" ||
        transaction.status === "cancelled"
      ) {
        return res.status(400).json({
          success: false,
          message: "Transaksi sudah tidak dapat dibatalkan",
        });
      }

      const existingApproval = await prisma.approvals.findFirst({
        where: {
          action_type: "cancel_transaction",
          entity_type: "transaction",
          entity_id: transactionId,
          status: "pending",
        },
      });

      if (existingApproval) {
        return res.status(409).json({
          success: false,
          message: "Pengajuan pembatalan masih menunggu Owner",
        });
      }

      const reason =
        typeof req.body.reason === "string"
          ? req.body.reason.trim()
          : "";

      if (!reason) {
        return res.status(400).json({
          success: false,
          message: "Alasan pembatalan wajib diisi",
        });
      }

      const approval = await prisma.approvals.create({
        data: {
          requested_by: getUserId(req),
          action_type: "cancel_transaction",
          entity_type: "transaction",
          entity_id: transactionId,
          request_data: {
            transaction_id: transactionId.toString(),
          } as any,
          reason,
        },
      });

      await notifyOwners(
        "Pengajuan Pembatalan Transaksi",
        `Admin mengajukan pembatalan transaksi ${transaction.transaction_code}.`,
        approval.id
      );

      return res.status(201).json({
        success: true,
        message: "Pengajuan pembatalan berhasil dikirim kepada Owner",
        data: serialize(approval),
      });
    } catch (error) {
      console.error("CREATE CANCELLATION APPROVAL ERROR:", error);

      return res.status(500).json({
        success: false,
        message: "Gagal mengajukan pembatalan transaksi",
      });
    }
  }
);

// ==========================================
// 3. MELIHAT DAFTAR PENGAJUAN
// GET /api/v1/approvals
// Owner: semua pengajuan
// Admin: pengajuan miliknya sendiri
// ==========================================

router.get(
  "/approvals",
  verifyFirebaseToken,
  authorizeRoles("admin", "owner"),
  async (req: AuthenticatedRequest, res) => {
    try {
      const isOwner = req.user!.roles.includes("owner");

      const status =
        typeof req.query.status === "string"
          ? req.query.status
          : undefined;

      const validStatuses = [
        "pending",
        "approved",
        "rejected",
        "cancelled",
      ];

      if (status && !validStatuses.includes(status)) {
        return res.status(400).json({
          success: false,
          message: "Status approval tidak valid",
        });
      }

      const where: any = {
        ...(isOwner ? {} : { requested_by: getUserId(req) }),
        ...(status ? { status } : {}),
      };

      const approvals = await prisma.approvals.findMany({
        where,
        include: {
          users_approvals_requested_byTousers: {
            select: {
              id: true,
              full_name: true,
              email: true,
            },
          },
          users_approvals_approved_byTousers: {
            select: {
              id: true,
              full_name: true,
              email: true,
            },
          },
        },
        orderBy: {
          requested_at: "desc",
        },
      });

      return res.json({
        success: true,
        message: "Data pengajuan approval berhasil diambil",
        data: serialize(approvals),
      });
    } catch (error) {
      console.error("GET APPROVALS ERROR:", error);

      return res.status(500).json({
        success: false,
        message: "Gagal mengambil data approval",
      });
    }
  }
);

// ==========================================
// 4. OWNER MENYETUJUI / MENOLAK PENGAJUAN
// PATCH /api/v1/approvals/:id/review
// ==========================================

router.patch(
  "/approvals/:id/review",
  verifyFirebaseToken,
  authorizeRoles("owner"),
  async (req: AuthenticatedRequest, res) => {
    try {
      const approvalId = parseId(req.params.id);

      if (!approvalId) {
        return res.status(400).json({
          success: false,
          message: "ID approval tidak valid",
        });
      }

      const { status, approval_notes } = req.body;

      if (!["approved", "rejected"].includes(status)) {
        return res.status(400).json({
          success: false,
          message: "Status hanya boleh approved atau rejected",
        });
      }

      if (
        approval_notes !== undefined &&
        typeof approval_notes !== "string"
      ) {
        return res.status(400).json({
          success: false,
          message: "Catatan approval harus berupa teks",
        });
      }

      const ownerId = getUserId(req);

      const result = await prisma.$transaction(async (tx: any) => {
        const approval = await tx.approvals.findUnique({
          where: {
            id: approvalId,
          },
        });

        if (!approval) {
          throw new Error("APPROVAL_NOT_FOUND");
        }

        if (approval.status !== "pending") {
          throw new Error("APPROVAL_ALREADY_REVIEWED");
        }

        if (approval.requested_by === ownerId) {
          throw new Error("CANNOT_APPROVE_OWN_REQUEST");
        }

        // ----------------------------------
        // PENGAJUAN DISETUJUI
        // ----------------------------------

        if (status === "approved") {
          // Verifikasi pembayaran
          if (approval.action_type === "verify_payment") {
            if (approval.entity_type !== "transaction_payment" || !approval.entity_id) {
              throw new Error("INVALID_APPROVAL_DATA");
            }

            const payment = await tx.transaction_payments.findUnique({
              where: {
                id: approval.entity_id,
              },
              include: {
                transactions: true,
              },
            });

            if (!payment || payment.payment_status !== "pending") {
              throw new Error("PAYMENT_NOT_PENDING");
            }

            const transaction = payment.transactions;

            if (
              transaction.status === "completed" ||
              transaction.status === "cancelled"
            ) {
              throw new Error("TRANSACTION_NOT_PROCESSABLE");
            }

            const verifiedPayments = await tx.transaction_payments.aggregate({
              where: {
                transaction_id: transaction.id,
                payment_status: "verified",
              },
              _sum: {
                amount: true,
              },
            });

            const verifiedTotal = Number(
              verifiedPayments._sum.amount ?? 0
            );

            const newTotal = verifiedTotal + Number(payment.amount);

            if (newTotal > Number(transaction.total_amount)) {
              throw new Error("PAYMENT_EXCEEDS_TOTAL");
            }

            await tx.transaction_payments.update({
              where: {
                id: payment.id,
              },
              data: {
                payment_status: "verified",
                verified_by: ownerId,
                payment_date: payment.payment_date ?? new Date(),
              },
            });

            await tx.activity_logs.create({
              data: {
                user_id: ownerId,
                action: "verify_payment",
                entity_type: "transaction_payment",
                entity_id: payment.id,
                new_values: {
                  payment_status: "verified",
                  verified_by: ownerId.toString(),
                },
              },
            });

            // Transaksi otomatis selesai jika pembayaran lunas.
            if (newTotal >= Number(transaction.total_amount)) {
              await tx.transactions.update({
                where: {
                  id: transaction.id,
                },
                data: {
                  status: "completed",
                  updated_at: new Date(),
                },
              });

              await tx.transaction_status_history.create({
                data: {
                  transaction_id: transaction.id,
                  old_status: transaction.status,
                  new_status: "completed",
                  changed_by: ownerId,
                  notes: "Transaksi selesai otomatis setelah pembayaran lunas dan diverifikasi Owner.",
                },
              });

              const items = await tx.transaction_items.findMany({
                where: {
                  transaction_id: transaction.id,
                },
                select: {
                  vehicle_id: true,
                },
              });

              for (const item of items) {
                await tx.vehicles.updateMany({
                  where: {
                    id: item.vehicle_id,
                    status: "reserved",
                  },
                  data: {
                    status: "sold",
                    updated_at: new Date(),
                  },
                });
              }
            } else if (transaction.status === "pending") {
              await tx.transactions.update({
                where: {
                  id: transaction.id,
                },
                data: {
                  status: "processing",
                  updated_at: new Date(),
                },
              });

              await tx.transaction_status_history.create({
                data: {
                  transaction_id: transaction.id,
                  old_status: "pending",
                  new_status: "processing",
                  changed_by: ownerId,
                  notes: "Pembayaran pertama telah diverifikasi Owner.",
                },
              });
            }
          }

          // Pembatalan transaksi
          else if (approval.action_type === "cancel_transaction") {
            if (approval.entity_type !== "transaction" || !approval.entity_id) {
              throw new Error("INVALID_APPROVAL_DATA");
            }

            const transaction = await tx.transactions.findUnique({
              where: {
                id: approval.entity_id,
              },
              include: {
                transaction_items: true,
              },
            });

            if (!transaction) {
              throw new Error("TRANSACTION_NOT_FOUND");
            }

            if (
              transaction.status === "completed" ||
              transaction.status === "cancelled"
            ) {
              throw new Error("TRANSACTION_NOT_CANCELLABLE");
            }

            await tx.transactions.update({
              where: {
                id: transaction.id,
              },
              data: {
                status: "cancelled",
                updated_at: new Date(),
              },
            });

            await tx.transaction_status_history.create({
              data: {
                transaction_id: transaction.id,
                old_status: transaction.status,
                new_status: "cancelled",
                changed_by: ownerId,
                notes: approval.reason ?? "Pembatalan disetujui Owner.",
              },
            });

            for (const item of transaction.transaction_items) {
              await tx.vehicles.updateMany({
                where: {
                  id: item.vehicle_id,
                  status: "reserved",
                },
                data: {
                  status: "available",
                  updated_at: new Date(),
                },
              });
            }

            await tx.activity_logs.create({
              data: {
                user_id: ownerId,
                action: "cancel_transaction",
                entity_type: "transaction",
                entity_id: transaction.id,
                old_values: {
                  status: transaction.status,
                },
                new_values: {
                  status: "cancelled",
                },
              },
            });
          } else {
            throw new Error("UNSUPPORTED_APPROVAL_ACTION");
          }
        }

        // ----------------------------------
        // UPDATE STATUS APPROVAL
        // ----------------------------------

        const updatedApproval = await tx.approvals.update({
          where: {
            id: approval.id,
          },
          data: {
            status,
            approved_by: ownerId,
            approval_notes:
              typeof approval_notes === "string"
                ? approval_notes.trim()
                : null,
            reviewed_at: new Date(),
          },
        });

        // Notifikasi kepada Admin yang mengajukan.
        await tx.notifications.create({
          data: {
            user_id: approval.requested_by,
            title:
              status === "approved"
                ? "Pengajuan Disetujui"
                : "Pengajuan Ditolak",
            message:
              status === "approved"
                ? "Pengajuan kamu telah disetujui Owner."
                : "Pengajuan kamu ditolak Owner.",
            notification_type: "approval",
            reference_type: "approval",
            reference_id: approval.id,
          },
        });

        await tx.activity_logs.create({
          data: {
            user_id: ownerId,
            action:
              status === "approved"
                ? "approve_request"
                : "reject_request",
            entity_type: "approval",
            entity_id: approval.id,
            old_values: {
              status: "pending",
            },
            new_values: {
              status,
              approval_notes: approval_notes ?? null,
            },
          },
        });

        return updatedApproval;
      });

      return res.json({
        success: true,
        message:
          status === "approved"
            ? "Pengajuan berhasil disetujui"
            : "Pengajuan berhasil ditolak",
        data: serialize(result),
      });
    } catch (error: any) {
      console.error("REVIEW APPROVAL ERROR:", error);

      const errorMessages: Record<string, string> = {
        APPROVAL_NOT_FOUND: "Pengajuan approval tidak ditemukan",
        APPROVAL_ALREADY_REVIEWED: "Pengajuan sudah pernah diproses",
        CANNOT_APPROVE_OWN_REQUEST: "Owner tidak dapat menyetujui pengajuannya sendiri",
        INVALID_APPROVAL_DATA: "Data pengajuan tidak valid",
        PAYMENT_NOT_PENDING: "Pembayaran sudah tidak berstatus pending",
        TRANSACTION_NOT_PROCESSABLE: "Transaksi sudah tidak dapat diproses",
        PAYMENT_EXCEEDS_TOTAL: "Jumlah pembayaran melebihi total transaksi",
        TRANSACTION_NOT_FOUND: "Transaksi tidak ditemukan",
        TRANSACTION_NOT_CANCELLABLE: "Transaksi sudah tidak dapat dibatalkan",
        UNSUPPORTED_APPROVAL_ACTION: "Jenis pengajuan tidak didukung",
      };

      const message = errorMessages[error.message];

      if (message) {
        const statusCode =
          error.message === "APPROVAL_NOT_FOUND" ||
          error.message === "TRANSACTION_NOT_FOUND"
            ? 404
            : 400;

        return res.status(statusCode).json({
          success: false,
          message,
        });
      }

      return res.status(500).json({
        success: false,
        message: "Gagal memproses pengajuan approval",
      });
    }
  }
);

export default router;
