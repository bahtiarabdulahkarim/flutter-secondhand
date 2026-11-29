import { prisma } from "../config/database.js";

type Db = Pick<typeof prisma, "notifications">;

export interface NotifyInput {
  userId: bigint;
  title: string;
  message: string;
  type: string; // contoh: transaction, test_drive, system
  referenceType?: string;
  referenceId?: bigint;
}

// Buat notifikasi in-app. Gagal kirim notifikasi TIDAK boleh menggagalkan proses utama.
export async function notify(input: NotifyInput, db: Db = prisma) {
  try {
    return await db.notifications.create({
      data: {
        user_id: input.userId,
        title: input.title.slice(0, 200),
        message: input.message,
        notification_type: input.type.slice(0, 50),
        reference_type: input.referenceType ?? null,
        reference_id: input.referenceId ?? null,
      },
    });
  } catch (error) {
    console.error("NOTIFY ERROR:", error);
    return null;
  }
}

// Kirim notifikasi ke semua admin & owner aktif (kecuali aktor yang memicu aksi).
export async function notifyStaff(
  input: Omit<NotifyInput, "userId">,
  excludeUserId?: bigint
) {
  try {
    const staff = await prisma.users.findMany({
      where: {
        is_active: true,
        deleted_at: null,
        ...(excludeUserId ? { id: { not: excludeUserId } } : {}),
        user_roles_user_roles_user_idTousers: {
          some: { roles: { role_name: { in: ["admin", "owner"] } } },
        },
      },
      select: { id: true },
    });

    if (staff.length === 0) return 0;

    const result = await prisma.notifications.createMany({
      data: staff.map((s) => ({
        user_id: s.id,
        title: input.title.slice(0, 200),
        message: input.message,
        notification_type: input.type.slice(0, 50),
        reference_type: input.referenceType ?? null,
        reference_id: input.referenceId ?? null,
      })),
    });

    return result.count;
  } catch (error) {
    console.error("NOTIFY STAFF ERROR:", error);
    return 0;
  }
}
