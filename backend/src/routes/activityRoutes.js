// /api/activities  (semua butuh token)
const express = require('express');
const requireAuth = require('../middleware/auth');
const c = require('../controllers/activityController');

const router = express.Router();
router.use(requireAuth);

router.get('/', c.list);
router.delete('/', c.removeAll);
router.put('/logs/:id', c.upsertLog);
router.delete('/logs/:id', c.removeLog);
router.get('/saved', c.listSaved);
router.put('/saved/:activityId', c.save);
router.delete('/saved/:activityId', c.unsave);

module.exports = router;
