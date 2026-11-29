import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import {
  cert,
  getApps,
  initializeApp,
} from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";

// Membaca Firebase Service Account (dari Env Variable saat di Railway, atau file lokal saat di laptop)
const serviceAccount = process.env.FIREBASE_SERVICE_ACCOUNT
  ? JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT)
  : JSON.parse(
      readFileSync(resolve(process.cwd(), "serviceAccountKey.json"), "utf8")
    );

// Inisialisasi Firebase Admin
const firebaseApp =
  getApps().length > 0
    ? getApps()[0]
    : initializeApp({
        credential: cert(serviceAccount),
      });

// Firebase Authentication
export const firebaseAuth = getAuth(firebaseApp);

console.log(
  "Firebase Admin berhasil diinisialisasi:",
  firebaseApp.name
);