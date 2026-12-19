const express = require('express');
const router = express.Router();
const {
  createOrder,
  handlePayOSWebhook,
  confirmPayment,
  confirmReceived,
  cancelOrder,
  getMyOrders,
} = require('../controllers/orderController');
const { authenticateToken } = require('../middlewares/authMiddleware');

router.post('/payos-webhook', handlePayOSWebhook);
router.get('/payos-return', (req, res) => {
  res.json({
    success: true,
    status: req.query.status || 'unknown',
    message: 'Bạn có thể quay lại ứng dụng UniPass Student Market.',
  });
});

router.get('/my', authenticateToken, getMyOrders);
router.post('/', authenticateToken, createOrder);
router.patch('/:id/confirm-payment', authenticateToken, confirmPayment);
router.patch('/:id/confirm-received', authenticateToken, confirmReceived);
router.patch('/:id/cancel', authenticateToken, cancelOrder);

module.exports = router;
