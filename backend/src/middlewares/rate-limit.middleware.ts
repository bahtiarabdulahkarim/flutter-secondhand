import type { Request, Response, NextFunction } from "express";

interface RateLimitOptions {
  windowMs: number;
  max: number;
  message?: string;
  keyPrefix?: string;
}

interface Bucket {
  count: number;
  resetAt: number;
}

// Rate limiter in-memory (tanpa dependensi tambahan).
// Untuk deployment multi-instance, ganti dengan express-rate-limit + Redis store.
export function rateLimit(options: RateLimitOptions) {
  const {
    windowMs,
    max,
    message = "Terlalu banyak permintaan, coba lagi nanti",
    keyPrefix = "rl",
  } = options;

  const buckets = new Map<string, Bucket>();

  // Bersihkan bucket kedaluwarsa agar memori tidak membengkak
  const cleaner = setInterval(() => {
    const now = Date.now();
    for (const [key, bucket] of buckets) {
      if (bucket.resetAt <= now) buckets.delete(key);
    }
  }, Math.max(windowMs, 60_000));
  cleaner.unref();

  return (req: Request, res: Response, next: NextFunction) => {
    const now = Date.now();
    const key = `${keyPrefix}:${req.ip ?? "unknown"}`;

    let bucket = buckets.get(key);

    if (!bucket || bucket.resetAt <= now) {
      bucket = { count: 0, resetAt: now + windowMs };
      buckets.set(key, bucket);
    }

    bucket.count++;

    const remaining = Math.max(0, max - bucket.count);
    res.setHeader("RateLimit-Limit", String(max));
    res.setHeader("RateLimit-Remaining", String(remaining));
    res.setHeader(
      "RateLimit-Reset",
      String(Math.ceil((bucket.resetAt - now) / 1000))
    );

    if (bucket.count > max) {
      res.setHeader(
        "Retry-After",
        String(Math.ceil((bucket.resetAt - now) / 1000))
      );
      return res.status(429).json({ success: false, message });
    }

    next();
  };
}

// Batas umum untuk seluruh API
export const globalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 600,
  keyPrefix: "global",
});

// Batas ketat untuk endpoint sensitif (auth, upload)
export const strictLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 60,
  keyPrefix: "strict",
  message: "Terlalu banyak percobaan, coba lagi dalam beberapa menit",
});
