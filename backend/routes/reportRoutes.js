const express = require('express');
const router = express.Router();
const { createReport } = require('../controllers/reportController');
const { authenticateToken } = require('../middlewares/authMiddleware');

router.post('/', authenticateToken, createReport);

module.exports = router;
