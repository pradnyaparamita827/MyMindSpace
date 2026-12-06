// /api/reminder  (semua butuh token)
const express = require('express');
const requireAuth = require('../middleware/auth');
const c = require('../controllers/reminderController');

const router = express.Router();
router.use(requireAuth);

router.get('/', c.get);
router.put('/', c.save);

module.exports = router;
