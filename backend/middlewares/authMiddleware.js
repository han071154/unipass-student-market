const jwt = require('jsonwebtoken');

/**
 * Middleware xác thực JWT từ header Authorization: Bearer <token>
 */
function authenticateToken(req, res, next) {
  const authHeader = req.headers.authorization;
  const token = authHeader && authHeader.startsWith('Bearer ')
    ? authHeader.slice(7)
    : null;

  if (!token) {
    return res.status(401).json({
      success: false,
      message: 'Thiếu token xác thực. Vui lòng đăng nhập.',
    });
  }

  try {
    const secret = process.env.JWT_SECRET || 'unipass_dev_secret_key_change_in_production';
    const decoded = jwt.verify(token, secret);
    req.user = decoded;
    return next();
  } catch (err) {
    return res.status(401).json({
      success: false,
      message: 'Token không hợp lệ hoặc đã hết hạn.',
    });
  }
}

/**
 * Middleware phân quyền theo role (vd: 'admin', 'user')
 */
function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user || !allowedRoles.includes(req.user.role)) {
      return res.status(403).json({
        success: false,
        message: 'Bạn không có quyền thực hiện thao tác này.',
      });
    }
    return next();
  };
}

module.exports = {
  authenticateToken,
  requireRole,
};
