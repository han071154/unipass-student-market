require('dotenv').config();
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const textbookRoutes = require('./routes/textbookRoutes');
const orderRoutes = require('./routes/orderRoutes');
const reviewRoutes = require('./routes/reviewRoutes');
const aiRoutes = require('./routes/aiRoutes');
const reportRoutes = require('./routes/reportRoutes');
const moderatorRoutes = require('./routes/moderatorRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

app.get('/api/health', (req, res) => {
  res.json({
    success: true,
    service: 'UniPass Student Market API v2',
    timestamp: new Date().toISOString(),
  });
});

// Trang thanh toán giả lập khi chưa điền PAYOS_CLIENT_ID / API_KEY / CHECKSUM_KEY trong .env
app.get('/mock-payos/:orderCode', (req, res) => {
  const { orderCode } = req.params;
  res.send(`<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>PayOS Sandbox - #${orderCode}</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f8fafc; color: #0f172a; display: flex; justify-content: center; padding: 32px 16px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 16px; max-width: 380px; width: 100%; padding: 24px; text-align: center; }
    .badge { display: inline-block; background: #e0f2fe; color: #0369a1; padding: 4px 10px; border-radius: 99px; font-size: 12px; font-weight: 700; }
    .qr { margin: 20px auto; width: 200px; height: 200px; background: #f1f5f9; border: 2px dashed #94a3b8; border-radius: 12px; display: flex; align-items: center; justify-content: center; font-weight: 700; color: #475569; }
    p { font-size: 14px; color: #64748b; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">CHẾ ĐỘ THỬ NGHIỆM (MOCK PAYOS)</span>
    <h2>Đơn hàng #${orderCode}</h2>
    <div class="qr">VietQR #${orderCode}</div>
    <p>Chưa cấu hình khóa PayOS thật trong <code>backend/.env</code>.</p>
    <p>Hãy quay lại ứng dụng UniPass và bấm <b>"Tôi đã chuyển khoản"</b> để kiểm tra luồng giữ tiền hộ (Escrow) 5% phí sàn.</p>
  </div>
</body>
</html>`);
});

app.use('/api/auth', authRoutes);
app.use('/api/textbooks', textbookRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/ai', aiRoutes);
app.use('/api/reports', reportRoutes);
app.use('/api/moderator', moderatorRoutes);
app.use('/api/admin', adminRoutes);

app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Route không tồn tại: ${req.method} ${req.originalUrl}`,
  });
});

// Global Error Handler
app.use((err, req, res, next) => {
  console.error('[API Error]', err);
  const statusCode = err.statusCode || (err.name === 'MulterError' ? 400 : 500);
  res.status(statusCode).json({
    success: false,
    message: err.message || 'Lỗi hệ thống nội bộ.',
  });
});

if (require.main === module) {
  app.listen(PORT, () => {
    console.log(`UniPass Student Market API v2 đang chạy tại http://localhost:${PORT}`);
  });
}

module.exports = app;
