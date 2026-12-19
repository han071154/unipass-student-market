const express = require('express');
const router = express.Router();
const {
  getDashboardStats,
  listAllUsers,
  listAllOrders,
  markOrderDisbursed,
} = require('../controllers/adminController');
const {
  authenticateToken,
  requireRole,
} = require('../middlewares/authMiddleware');

router.use(authenticateToken, requireRole('admin'));

router.get('/stats', getDashboardStats);
router.get('/users', listAllUsers);
router.get('/orders', listAllOrders);
router.patch('/orders/:id/disburse', markOrderDisbursed);

module.exports = router;
