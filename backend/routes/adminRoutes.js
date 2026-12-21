const express = require('express');
const router = express.Router();
const {
  getDashboardStats,
  listAllUsers,
  updateUserRole,
  toggleUserLock,
  listAllOrders,
  markOrderDisbursed,
  remindSellerBank,
  listBanRecommendations,
  resolveBanRecommendation,
} = require('../controllers/adminController');
const {
  authenticateToken,
  requireRole,
} = require('../middlewares/authMiddleware');

router.use(authenticateToken, requireRole('admin'));

router.get('/stats', getDashboardStats);
router.get('/users', listAllUsers);
router.patch('/users/:id/role', updateUserRole);
router.patch('/users/:id/lock', toggleUserLock);
router.get('/orders', listAllOrders);
router.patch('/orders/:id/disburse', markOrderDisbursed);
router.post('/orders/:id/remind-bank', remindSellerBank);
router.get('/ban-recommendations', listBanRecommendations);
router.patch('/ban-recommendations/:id/resolve', resolveBanRecommendation);

module.exports = router;
