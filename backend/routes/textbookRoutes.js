const express = require('express');
const router = express.Router();
const {
  listTextbooks,
  getMyTextbooks,
  getTextbookById,
  createTextbook,
  updateTextbook,
  deleteTextbook,
} = require('../controllers/textbookController');
const { authenticateToken } = require('../middlewares/authMiddleware');
const upload = require('../middlewares/uploadMiddleware');

router.get('/', listTextbooks);
router.get('/my/posts', authenticateToken, getMyTextbooks);
router.get('/:id', getTextbookById);
router.post('/', authenticateToken, upload.array('images', 5), createTextbook);
router.put('/:id', authenticateToken, upload.array('images', 5), updateTextbook);
router.delete('/:id', authenticateToken, deleteTextbook);

module.exports = router;
