// Pengamanan HTTP tanpa dependensi tambahan:
//  - securityHeaders : header keamanan setara pengaturan dasar Helmet
//  - rateLimit       : pembatas jumlah request (anti tebak-password / spam register)
//  - corsOptions     : CORS dibatasi, bukan "izinkan semua"
//
// Catatan: paket `helmet` dan `express-rate-limit` bisa dipakai sebagai
// pengganti kapan saja (npm install helmet express-rate-limit); fungsinya sama.

// ---------- header keamanan ----------
function securityHeaders(req, res, next) {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('X-DNS-Prefetch-Control', 'off');
  res.setHeader('X-Permitted-Cross-Domain-Policies', 'none');
  res.setHeader('Referrer-Policy', 'no-referrer');
  res.setHeader('Content-Security-Policy', "default-src 'none'; frame-ancestors 'none'");
  res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
  // Data pribadi: jangan disimpan di cache browser/proxy.
  res.setHeader('Cache-Control', 'no-store');
  // HSTS hanya bermakna lewat HTTPS.
  if (req.secure || req.headers['x-forwarded-proto'] === 'https') {
    res.setHeader('Strict-Transport-Security', 'max-age=15552000; includeSubDomains');
  }
  next();
}

// ---------- pembatas request ----------
// Hitungan disimpan di memori server (cukup untuk satu proses; bila backend
// dijalankan di beberapa server, pakai penyimpanan bersama seperti Redis).
//   windowMs        : lama jendela waktu (ms)
//   max             : jumlah request maksimal per kunci dalam satu jendela
//   key(req)        : kunci pengelompokan (bawaan: alamat IP)
//   skipSuccessful  : hanya hitung request yang gagal (status >= 400),
//                     cocok untuk login: login benar tidak menghabiskan jatah
function rateLimit({ windowMs, max, key, skipSuccessful = false, message }) {
  const hits = new Map(); // kunci -> { count, resetAt }
  const keyOf = key || ((req) => req.ip || 'unknown');

  const sweep = setInterval(() => {
    const now = Date.now();
    for (const [k, v] of hits) if (v.resetAt <= now) hits.delete(k);
  }, Math.min(windowMs, 60_000));
  sweep.unref(); // jangan menahan proses agar tidak bisa berhenti

  return function limiter(req, res, next) {
    const k = keyOf(req);
    const now = Date.now();
    let entry = hits.get(k);
    if (!entry || entry.resetAt <= now) {
      entry = { count: 0, resetAt: now + windowMs };
      hits.set(k, entry);
    }

    if (entry.count >= max) {
      const retry = Math.max(1, Math.ceil((entry.resetAt - now) / 1000));
      res.setHeader('Retry-After', String(retry));
      return res.status(429).json({
        message: message || `Terlalu banyak percobaan. Coba lagi dalam ${Math.ceil(retry / 60)} menit.`,
      });
    }

    if (skipSuccessful) {
      res.on('finish', () => {
        if (res.statusCode >= 400) entry.count += 1;
      });
    } else {
      entry.count += 1;
    }
    next();
  };
}

// ---------- CORS ----------
// Aplikasi mobile tidak memakai CORS. CORS hanya relevan bila Flutter dijalankan
// sebagai WEB/browser. Aturan:
//  - CORS_ORIGINS di .env (pisahkan dengan koma) = daftar asal yang diizinkan
//  - kosong  = hanya localhost / 127.0.0.1 (untuk pengembangan)
function corsOptions() {
  const allowed = (process.env.CORS_ORIGINS || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const localhost = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

  return {
    origin(origin, callback) {
      if (!origin) return callback(null, true); // aplikasi mobile, curl, REST Client
      const ok = allowed.length > 0 ? allowed.includes(origin) : localhost.test(origin);
      callback(null, ok); // false = tanpa header CORS, browser memblokir
    },
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
    allowedHeaders: ['Content-Type', 'Authorization'],
    maxAge: 600,
  };
}

module.exports = { securityHeaders, rateLimit, corsOptions };
