const express = require('express');
const router = express.Router();
const {
  register,
  login,
  googleLogin,
  getMe,
  updateProfile,
  updateBankInfo,
  submitVerification,
  getMyNotifications,
  markNotificationRead,
} = require('../controllers/authController');
const { authenticateToken } = require('../middlewares/authMiddleware');
const upload = require('../middlewares/uploadMiddleware');

router.post('/register', register);
router.post('/login', login);
router.post('/google', googleLogin);
router.get('/me', authenticateToken, getMe);
router.put('/profile', authenticateToken, upload.single('avatar'), updateProfile);
router.put('/bank-info', authenticateToken, updateBankInfo);
router.post('/verify', authenticateToken, upload.single('document'), submitVerification);
router.get('/notifications', authenticateToken, getMyNotifications);
router.patch('/notifications/:id/read', authenticateToken, markNotificationRead);

module.exports = router;
