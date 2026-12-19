const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { getSupabaseClient } = require('../config/supabase');

function signUserToken(user) {
  const secret = process.env.JWT_SECRET || 'unipass_dev_secret_key_change_in_production';
  const expiresIn = process.env.JWT_EXPIRES_IN || '7d';
  return jwt.sign(
    {
      id: user.id,
      email: user.email,
      role: user.role,
    },
    secret,
    { expiresIn }
  );
}

function sanitizeUser(user) {
  if (!user) return null;
  const { password_hash, ...safeUser } = user;
  return safeUser;
}

/**
 * POST /api/auth/register
 */
async function register(req, res, next) {
  try {
    const { full_name, email, password, student_id, university } = req.body;

    if (!full_name || !email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập đầy đủ họ tên, email và mật khẩu.',
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Mật khẩu phải có ít nhất 6 ký tự.',
      });
    }

    const supabase = getSupabaseClient();
    const normalizedEmail = email.trim().toLowerCase();

    const { data: existing, error: findErr } = await supabase
      .from('users')
      .select('id')
      .eq('email', normalizedEmail)
      .maybeSingle();

    if (findErr) throw findErr;

    if (existing) {
      return res.status(409).json({
        success: false,
        message: 'Email này đã được đăng ký.',
      });
    }

    const password_hash = await bcrypt.hash(password, 10);

    const { data: createdUser, error: insertErr } = await supabase
      .from('users')
      .insert({
        full_name: full_name.trim(),
        email: normalizedEmail,
        password_hash,
        role: 'user',
        student_id: student_id ? student_id.trim() : null,
        university: university ? university.trim() : null,
      })
      .select('*')
      .single();

    if (insertErr) throw insertErr;

    const token = signUserToken(createdUser);

    return res.status(201).json({
      success: true,
      message: 'Đăng ký thành công.',
      data: {
        token,
        user: sanitizeUser(createdUser),
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/auth/login
 */
async function login(req, res, next) {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập email và mật khẩu.',
      });
    }

    const supabase = getSupabaseClient();
    const normalizedEmail = email.trim().toLowerCase();

    const { data: user, error: findErr } = await supabase
      .from('users')
      .select('*')
      .eq('email', normalizedEmail)
      .maybeSingle();

    if (findErr) throw findErr;

    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Email hoặc mật khẩu không đúng.',
      });
    }

    const isMatch = await bcrypt.compare(password, user.password_hash);
    if (!isMatch) {
      return res.status(401).json({
        success: false,
        message: 'Email hoặc mật khẩu không đúng.',
      });
    }

    const token = signUserToken(user);

    return res.json({
      success: true,
      message: 'Đăng nhập thành công.',
      data: {
        token,
        user: sanitizeUser(user),
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/auth/google
 * Xác thực Google id_token từ Flutter và đăng nhập / tự tạo tài khoản
 */
async function googleLogin(req, res, next) {
  try {
    const { id_token } = req.body;
    if (!id_token) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu id_token từ Google.',
      });
    }

    const verifyRes = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(id_token)}`
    );
    if (!verifyRes.ok) {
      return res.status(401).json({
        success: false,
        message: 'Google token không hợp lệ hoặc đã hết hạn.',
      });
    }

    const payload = await verifyRes.json();
    const expectedClientId = process.env.GOOGLE_CLIENT_ID;
    if (expectedClientId && payload.aud !== expectedClientId) {
      return res.status(401).json({
        success: false,
        message: 'Google token không khớp Client ID của ứng dụng.',
      });
    }

    if (!payload.email || payload.email_verified !== 'true') {
      return res.status(401).json({
        success: false,
        message: 'Tài khoản Google chưa xác minh email.',
      });
    }

    const supabase = getSupabaseClient();
    const normalizedEmail = payload.email.trim().toLowerCase();

    let { data: user, error: findErr } = await supabase
      .from('users')
      .select('*')
      .eq('email', normalizedEmail)
      .maybeSingle();

    if (findErr) throw findErr;

    if (!user) {
      const { data: createdUser, error: insertErr } = await supabase
        .from('users')
        .insert({
          full_name: payload.name || normalizedEmail.split('@')[0],
          email: normalizedEmail,
          password_hash: 'GOOGLE_OAUTH_NO_PASSWORD',
          role: 'user',
          avatar_url: payload.picture || null,
        })
        .select('*')
        .single();

      if (insertErr) throw insertErr;
      user = createdUser;
    }

    const token = signUserToken(user);

    return res.json({
      success: true,
      message: 'Đăng nhập Google thành công.',
      data: {
        token,
        user: sanitizeUser(user),
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/auth/me
 */
async function getMe(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data: user, error } = await supabase
      .from('users')
      .select('*')
      .eq('id', req.user.id)
      .maybeSingle();

    if (error) throw error;
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy người dùng.',
      });
    }

    return res.json({
      success: true,
      data: sanitizeUser(user),
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PUT /api/auth/bank-info
 * Người bán cập nhật thông tin ngân hàng để Admin giải ngân khi giao dịch PayOS
 */
async function updateBankInfo(req, res, next) {
  try {
    const { bank_name, bank_account_number, bank_account_name } = req.body;
    if (!bank_name || !bank_account_number || !bank_account_name) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập đầy đủ Tên ngân hàng, Số tài khoản và Tên chủ tài khoản.',
      });
    }

    const supabase = getSupabaseClient();
    const { data: updated, error } = await supabase
      .from('users')
      .update({
        bank_name: bank_name.trim(),
        bank_account_number: bank_account_number.trim(),
        bank_account_name: bank_account_name.trim().toUpperCase(),
      })
      .eq('id', req.user.id)
      .select('*')
      .single();

    if (error) throw error;

    return res.json({
      success: true,
      message: 'Đã lưu thông tin ngân hàng nhận tiền.',
      data: sanitizeUser(updated),
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  register,
  login,
  googleLogin,
  getMe,
  updateBankInfo,
};
