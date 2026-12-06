// Daftar URL untuk bagian autentikasi. Prefix "/api/auth" dipasang di app.js.
const express = require('express');
const requireAuth = require('../middleware/auth');
const auth = require('../controllers/authController');

const router = express.Router();

router.post('/register', auth.register);
router.post('/login', auth.login);

router.get('/me', requireAuth, auth.getMe);
router.patch('/me', requireAuth, auth.updateMe);
router.delete('/me', requireAuth, auth.deleteMe);

module.exports = router;
