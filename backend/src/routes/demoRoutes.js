// /api/demo  (butuh token akun demo)
const express = require('express');
const requireAuth = require('../middleware/auth');
const c = require('../controllers/demoController');

const router = express.Router();
router.post('/seed', requireAuth, c.seed);

module.exports = router;
