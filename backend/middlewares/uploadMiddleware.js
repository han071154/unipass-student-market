const multer = require('multer');

const ALLOWED_MIME_TYPES = new Set([
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
]);

const storage = multer.memoryStorage();

const upload = multer({
  storage,
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB / ảnh
    files: 5, // Tối đa 5 ảnh / bài đăng
  },
  fileFilter: (req, file, cb) => {
    if (ALLOWED_MIME_TYPES.has(file.mimetype)) {
      cb(null, true);
    } else {
      const err = new Error('Chỉ hỗ trợ định dạng ảnh JPG, PNG hoặc WebP.');
      err.statusCode = 400;
      cb(err, false);
    }
  },
});

module.exports = upload;
