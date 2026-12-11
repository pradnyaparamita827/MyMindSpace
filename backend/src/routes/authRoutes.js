// Daftar URL untuk bagian autentikasi. Prefix "/api/auth" dipasang di app.js.
const express = require('express');
const requireAuth = require('../middleware/auth');
const auth = require('../controllers/authController');
const { rateLimit } = require('../middleware/security');

const router = express.Router();

const minutes = (n) => n * 60 * 1000;
const num = (name, fallback) => Number(process.env[name]) || fallback;

// Login: maksimal 8 percobaan GAGAL per email+IP dalam 15 menit (login benar tidak dihitung),
// dan 40 gagal per IP supaya satu pelaku tidak bisa mencoba banyak email.
const loginByAccount = rateLimit({
  windowMs: minutes(15),
  max: num('RATE_LIMIT_LOGIN_MAX', 8),
  skipSuccessful: true,
  key: (req) => `${req.ip}|${String(req.body?.email ?? '').trim().toLowerCase()}`,
});
const loginByIp = rateLimit({
  windowMs: minutes(15),
  max: num('RATE_LIMIT_LOGIN_IP_MAX', 40),
  skipSuccessful: true,
});
// Register: maksimal 10 pendaftaran per IP per jam.
const registerLimit = rateLimit({
  windowMs: minutes(60),
  max: num('RATE_LIMIT_REGISTER_MAX', 10),
  message: 'Terlalu banyak pendaftaran dari perangkat ini. Coba lagi nanti.',
});

router.post('/register', registerLimit, auth.register);
router.post('/login', loginByIp, loginByAccount, auth.login);

router.post('/logout', requireAuth, auth.logout);

router.get('/me', requireAuth, auth.getMe);
router.patch('/me', requireAuth, auth.updateMe);
router.delete('/me', requireAuth, auth.deleteMe);

module.exports = router;
