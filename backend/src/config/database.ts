import "dotenv/config";
import { PrismaMariaDb } from "@prisma/adapter-mariadb";
import { PrismaClient } from "../generated/prisma/client.js";

const adapter = new PrismaMariaDb({
  host: process.env.DATABASE_HOST || "localhost",
  port: Number(process.env.DATABASE_PORT || 3306),
  user: process.env.DATABASE_USER || "root",
  password: process.env.DATABASE_PASSWORD || "",
  database: process.env.DATABASE_NAME || "db_secondhand",
  connectionLimit: 5,
  // Wajib ditambah agar diterima oleh TiDB Cloud:
  ssl: process.env.DATABASE_HOST && process.env.DATABASE_HOST !== "localhost"
    ? { rejectUnauthorized: true }
    : undefined,
});

export const prisma = new PrismaClient({
  adapter,
});