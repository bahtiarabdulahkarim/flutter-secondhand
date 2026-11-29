// BigInt, Date, dan Decimal -> tipe yang aman untuk JSON
export function serializeBigInt(value: any): any {
  if (typeof value === "bigint") return value.toString();
  if (value instanceof Date) return value.toISOString();
  if (Array.isArray(value)) return value.map(serializeBigInt);

  if (value !== null && typeof value === "object") {
    if (typeof value.toFixed === "function" && typeof value.toString === "function" && value.constructor?.name === "Decimal") {
      return value.toString();
    }
    return Object.fromEntries(
      Object.entries(value).map(([k, v]) => [k, serializeBigInt(v)])
    );
  }

  return value;
}

export function parseId(value: unknown, message = "ID tidak valid"): bigint {
  if (typeof value !== "string" && typeof value !== "number") {
    throw new HttpError(400, message);
  }
  const str = String(value);
  if (!/^[1-9]\d{0,18}$/.test(str)) throw new HttpError(400, message);
  return BigInt(str);
}

export class HttpError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

export function parsePagination(
  query: Record<string, unknown>,
  defaultLimit = 10,
  maxLimit = 100
) {
  const page = Math.max(1, Number.parseInt(String(query.page ?? "1"), 10) || 1);
  const limit = Math.min(
    maxLimit,
    Math.max(1, Number.parseInt(String(query.limit ?? defaultLimit), 10) || defaultLimit)
  );
  return { page, limit, skip: (page - 1) * limit };
}
