// /api/reflections  (semua butuh token)
const express = require('express');
const requireAuth = require('../middleware/auth');
const c = require('../controllers/reflectionController');

const router = express.Router();
router.use(requireAuth);

router.get('/', c.list);
router.delete('/', c.removeAll);
router.get('/:id', c.getOne);
router.put('/:id', c.upsert);
router.delete('/:id', c.remove);

module.exports = router;
