
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");

initializeApp();

/**
 * Memberikan custom claim role=authenticated
 * kepada pengguna yang sudah login menggunakan Firebase.
 */
exports.enableSupabaseStorage = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Pengguna harus login terlebih dahulu."
    );
  }

  try {
    const uid = request.auth.uid;
    const auth = getAuth();

    const user = await auth.getUser(uid);
    const existingClaims = user.customClaims || {};

    await auth.setCustomUserClaims(uid, {
      ...existingClaims,
      role: "authenticated",
    });

    return {
      success: true,
      message: "Supabase authentication role berhasil diaktifkan.",
    };
  } catch (error) {
    console.error("Gagal mengatur custom claim:", error);

    throw new HttpsError(
      "internal",
      "Gagal mengaktifkan autentikasi Supabase."
    );
  }
});
