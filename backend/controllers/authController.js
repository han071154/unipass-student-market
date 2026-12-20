const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { getSupabaseClient, uploadImagesToStorage } = require('../config/supabase');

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
    const {
      full_name,
      email,
      password,
      account_type = 'student',
      student_id,
      university,
      area,
      phone,
    } = req.body;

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

    const validType = ['student', 'alumni', 'general'].includes(account_type)
      ? account_type
      : 'student';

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
        account_type: validType,
        student_id: student_id ? student_id.trim() : null,
        university: university ? university.trim() : null,
        area: area ? area.trim() : null,
        phone: phone ? phone.trim() : null,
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

    if (user.is_locked) {
      return res.status(403).json({
        success: false,
        message: `Tài khoản đã bị khóa${user.lock_reason ? `: ${user.lock_reason}` : '.'}`,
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
 * Hỗ trợ cả id_token (Android/iOS) và access_token (Flutter Web)
 */
async function googleLogin(req, res, next) {
  try {
    const { id_token, access_token } = req.body;
    if (!id_token && !access_token) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu id_token hoặc access_token từ Google.',
      });
    }

    let payload = null;
    if (id_token) {
      const verifyRes = await fetch(
        `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(id_token)}`
      );
      if (!verifyRes.ok) {
        return res.status(401).json({
          success: false,
          message: 'Google ID token không hợp lệ hoặc đã hết hạn.',
        });
      }
      payload = await verifyRes.json();
      const expectedClientId = process.env.GOOGLE_CLIENT_ID;
      if (expectedClientId && payload.aud !== expectedClientId) {
        return res.status(401).json({
          success: false,
          message: 'Google token không khớp Client ID của ứng dụng.',
        });
      }
    } else {
      const userInfoRes = await fetch(
        'https://www.googleapis.com/oauth2/v3/userinfo',
        { headers: { Authorization: `Bearer ${access_token}` } }
      );
      if (!userInfoRes.ok) {
        return res.status(401).json({
          success: false,
          message: 'Google access token không hợp lệ hoặc đã hết hạn.',
        });
      }
      payload = await userInfoRes.json();
    }

    const emailVerified =
      payload.email_verified === true || payload.email_verified === 'true';
    if (!payload.email || !emailVerified) {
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
          account_type: normalizedEmail.endsWith('.edu.vn') ? 'student' : 'general',
          avatar_url: payload.picture || null,
        })
        .select('*')
        .single();

      if (insertErr) throw insertErr;
      user = createdUser;
    }

    if (user.is_locked) {
      return res.status(403).json({
        success: false,
        message: `Tài khoản đã bị khóa${user.lock_reason ? `: ${user.lock_reason}` : '.'}`,
      });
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
 * PUT /api/auth/profile
 */
async function updateProfile(req, res, next) {
  try {
    const { full_name, account_type, university, area, phone, student_id } = req.body;
    const updates = {};

    if (full_name !== undefined && full_name.trim()) {
      updates.full_name = full_name.trim();
    }
    if (account_type !== undefined && ['student', 'alumni', 'general'].includes(account_type)) {
      updates.account_type = account_type;
    }
    if (university !== undefined) updates.university = university.trim() || null;
    if (area !== undefined) updates.area = area.trim() || null;
    if (phone !== undefined) updates.phone = phone.trim() || null;
    if (student_id !== undefined) updates.student_id = student_id.trim() || null;

    if (req.file) {
      const urls = await uploadImagesToStorage([req.file], `avatars/${req.user.id}`);
      if (urls.length > 0) updates.avatar_url = urls[0];
    }

    const supabase = getSupabaseClient();
    const { data: updated, error } = await supabase
      .from('users')
      .update(updates)
      .eq('id', req.user.id)
      .select('*')
      .single();

    if (error) throw error;

    return res.json({
      success: true,
      message: 'Cập nhật hồ sơ thành công.',
      data: sanitizeUser(updated),
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PUT /api/auth/bank-info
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

/**
 * POST /api/auth/verify
 * Gửi hồ sơ xác thực danh tính (thẻ SV / bằng tốt nghiệp / CCCD che số)
 */
async function submitVerification(req, res, next) {
  try {
    const { account_type = 'student', institution_or_area } = req.body;
    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng tải lên ảnh giấy tờ xác thực.',
      });
    }

    const validType = ['student', 'alumni', 'general'].includes(account_type)
      ? account_type
      : 'student';

    const urls = await uploadImagesToStorage([req.file], `verifications/${req.user.id}`);
    const document_url = urls[0];

    const supabase = getSupabaseClient();
    const { data: verification, error } = await supabase
      .from('verifications')
      .insert({
        user_id: req.user.id,
        account_type: validType,
        document_url,
        institution_or_area: institution_or_area ? institution_or_area.trim() : null,
        status: 'pending',
      })
      .select('*')
      .single();

    if (error) throw error;

    await supabase
      .from('users')
      .update({
        account_type: validType,
        verification_status: 'pending',
      })
      .eq('id', req.user.id);

    return res.status(201).json({
      success: true,
      message: 'Đã gửi hồ sơ xác thực. Cộng tác viên sẽ duyệt trong thời gian sớm nhất.',
      data: verification,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/auth/notifications
 */
async function getMyNotifications(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('notifications')
      .select('*')
      .eq('user_id', req.user.id)
      .order('created_at', { ascending: false })
      .limit(30);

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/auth/notifications/:id/read
 */
async function markNotificationRead(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { error } = await supabase
      .from('notifications')
      .update({ is_read: true })
      .eq('id', req.params.id)
      .eq('user_id', req.user.id);

    if (error) throw error;
    return res.json({ success: true });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  register,
  login,
  googleLogin,
  getMe,
  updateProfile,
  updateBankInfo,
  submitVerification,
  getMyNotifications,
  markNotificationRead,
};
