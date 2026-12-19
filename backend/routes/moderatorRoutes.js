const express = require('express');
const router = express.Router();
const {
  getModeratorStats,
  listPendingPosts,
  approvePost,
  rejectPost,
  listReports,
  resolveReport,
  listVerifications,
  reviewVerification,
} = require('../controllers/moderatorController');
const {
  authenticateToken,
  requireRole,
} = require('../middlewares/authMiddleware');

router.use(authenticateToken, requireRole('moderator', 'admin'));

router.get('/stats', getModeratorStats);
router.get('/posts/pending', listPendingPosts);
router.patch('/posts/:id/approve', approvePost);
router.patch('/posts/:id/reject', rejectPost);
router.get('/reports', listReports);
router.patch('/reports/:id/resolve', resolveReport);
router.get('/verifications', listVerifications);
router.patch('/verifications/:id/review', reviewVerification);

module.exports = router;
