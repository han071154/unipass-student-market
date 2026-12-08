const express = require('express');
const router = express.Router();
const {
  suggestPostDetails,
  recommendForStudent,
} = require('../controllers/aiController');
const { authenticateToken } = require('../middlewares/authMiddleware');

router.post('/suggest-post', authenticateToken, suggestPostDetails);
router.post('/recommend', recommendForStudent);

module.exports = router;
