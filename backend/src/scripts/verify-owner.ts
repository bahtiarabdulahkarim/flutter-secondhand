
import { firebaseAuth } from "../config/firebase.js";

const testAccounts = [
  {
    name: "Owner Testing",
    email: "owner.test@secondhand.local",
    uid: "rCq20KeBH8hgzGekZBIZa7trQlm1",
  },
  {
    name: "Admin Testing",
    email: "admin.test@secondhand.local",
    uid: "OXUj3lOhQEcsWGX7A3jeoXdwZj63",
  },
];

async function verifyTestAccounts() {
  try {
    for (const account of testAccounts) {
      const user = await firebaseAuth.getUser(account.uid);

      if (user.email !== account.email) {
        throw new Error(
          `Email tidak cocok untuk ${account.name}`
        );
      }

      if (!user.emailVerified) {
        await firebaseAuth.updateUser(account.uid, {
          emailVerified: true,
        });
      }

      console.log(`Berhasil: ${account.name}`);
      console.log(`Email: ${user.email}`);
      console.log("Email Verified: true");
      console.log("--------------------------");
    }
  } catch (error) {
    console.error("Gagal memverifikasi akun:", error);
    process.exitCode = 1;
  }
}

verifyTestAccounts();
