const { getSupabaseClient } = require('../config/supabase');

async function notifyUser(supabase, userId, title, body, type = 'admin') {
  try {
    await supabase.from('notifications').insert({
      user_id: userId,
      title,
      body,
      type,
    });
  } catch (_) {}
}

/**
 * GET /api/admin/stats
 * Thống kê chính xác doanh thu phí sàn 5% (từ đơn completed), GMV, 7 ngày gần nhất, cần xử lý ngay
 */
async function getDashboardStats(req, res, next) {
  try {
    const supabase = getSupabaseClient();

    const [
      { count: totalUsers, error: uErr },
      { count: totalBooks, error: bErr },
      { count: pendingPostsCount },
      { count: banRecsCount },
      { data: allOrders, error: oErr },
    ] = await Promise.all([
      supabase.from('users').select('id', { count: 'exact', head: true }),
      supabase.from('textbooks').select('id', { count: 'exact', head: true }),
      supabase.from('textbooks').select('id', { count: 'exact', head: true }).eq('status', 'pending_approval'),
      supabase.from('reports').select('id', { count: 'exact', head: true }).eq('status', 'ban_recommended'),
      supabase.from('orders').select('amount, platform_fee, seller_payout, payment_method, payment_status, order_status, payout_status, created_at'),
    ]);

    if (uErr) throw uErr;
    if (bErr) throw bErr;
    if (oErr) throw oErr;

    const orders = allOrders || [];
    const completedOrders = orders.filter((o) => o.order_status === 'completed');
    const totalGmv = completedOrders.reduce(
      (sum, o) => sum + (Number(o.amount) || 0),
      0
    );

    const completedPayos = completedOrders.filter(
      (o) => o.payment_method === 'payos'
    );
    const totalPlatformFee = completedPayos.reduce((sum, o) => {
      const fee = Number(o.platform_fee);
      return sum + (fee > 0 ? fee : Math.round((Number(o.amount) || 0) * 0.05));
    }, 0);

    const pendingPayoutsCount = orders.filter(
      (o) => o.payment_method === 'payos' && o.order_status === 'waiting_payout'
    ).length;

    const escrowHoldingAmount = orders
      .filter((o) => o.payment_method === 'payos' && o.order_status === 'paid_escrow')
      .reduce((sum, o) => sum + (Number(o.amount) || 0), 0);

    // Biểu đồ 7 ngày gần nhất theo múi giờ Việt Nam (+07:00)
    // Đếm tất cả đơn hàng tạo mới mỗi ngày (không tính đơn cancelled)
    const toVnDateKey = (dateInput) => {
      const d = new Date(dateInput);
      const vn = new Date(d.getTime() + 7 * 60 * 60 * 1000);
      return vn.toISOString().slice(0, 10);
    };

    const dailyMap = {};
    const labels = [];
    for (let i = 6; i >= 0; i--) {
      const d = new Date();
      d.setDate(d.getDate() - i);
      const key = toVnDateKey(d);
      const parts = key.split('-');
      const label = `${Number(parts[2])}/${Number(parts[1])}`;
      dailyMap[key] = { date: key, label, orders_count: 0, revenue: 0, fee: 0 };
      labels.push(key);
    }

    for (const o of orders) {
      if (!o.created_at || o.order_status === 'cancelled') continue;
      const key = toVnDateKey(o.created_at);
      if (!dailyMap[key]) continue;
      dailyMap[key].orders_count += 1;
      if (o.order_status === 'completed') {
        dailyMap[key].revenue += Number(o.amount) || 0;
        if (o.payment_method === 'payos') {
          const fee = Number(o.platform_fee);
          dailyMap[key].fee +=
            fee > 0 ? fee : Math.round((Number(o.amount) || 0) * 0.05);
        }
      }
    }

    return res.json({
      success: true,
      data: {
        total_users: totalUsers || 0,
        total_textbooks: totalBooks || 0,
        pending_posts_count: pendingPostsCount || 0,
        total_orders: orders.length,
        completed_orders: completedOrders.length,
        total_gmv: totalGmv,
        total_platform_fee: totalPlatformFee,
        pending_payouts_count: pendingPayoutsCount,
        escrow_holding_amount: escrowHoldingAmount,
        ban_recommendations_count: banRecsCount || 0,
        daily_chart: labels.map((k) => dailyMap[k]),
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/admin/users?q=&role=&accountType=
 */
async function listAllUsers(req, res, next) {
  try {
    const { q, role, accountType } = req.query;
    const supabase = getSupabaseClient();

    let query = supabase
      .from('users')
      .select(
        'id, full_name, email, role, account_type, student_id, university, area, phone, avatar_url, is_verified, verification_status, moderator_area, is_locked, lock_reason, rating_avg, rating_count, created_at'
      )
      .order('created_at', { ascending: false });

    if (role && ['user', 'moderator', 'admin'].includes(role)) {
      query = query.eq('role', role);
    }
    if (accountType && ['student', 'alumni', 'general'].includes(accountType)) {
      query = query.eq('account_type', accountType);
    }
    if (q && q.trim()) {
      const term = q.trim();
      query = query.or(`full_name.ilike.%${term}%,email.ilike.%${term}%`);
    }

    const { data, error } = await query;
    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/admin/users/:id/role
 * Cấp hoặc thu hồi quyền Moderator kèm khu vực phụ trách
 */
async function updateUserRole(req, res, next) {
  try {
    const { id } = req.params;
    const { role, moderator_area } = req.body;
    if (!['user', 'moderator'].includes(role)) {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể chuyển đổi giữa role user và moderator.',
      });
    }

    const supabase = getSupabaseClient();
    const { data: updated, error } = await supabase
      .from('users')
      .update({
        role,
        moderator_area: role === 'moderator' ? (moderator_area || 'Toàn khu vực') : null,
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await notifyUser(
      supabase,
      id,
      role === 'moderator' ? 'Bạn đã được cấp quyền Cộng tác viên' : 'Đã thu hồi quyền Cộng tác viên',
      role === 'moderator'
        ? `Khu vực phụ trách: ${moderator_area || 'Toàn khu vực'}.`
        : 'Tài khoản của bạn đã chuyển về quyền Thành viên.',
      'role'
    );

    const { password_hash, ...safeUser } = updated;
    return res.json({
      success: true,
      message: role === 'moderator' ? 'Đã cấp quyền Moderator.' : 'Đã thu hồi quyền Moderator.',
      data: safeUser,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/admin/users/:id/lock
 * Khóa / Mở khóa tài khoản vi phạm
 */
async function toggleUserLock(req, res, next) {
  try {
    const { id } = req.params;
    const { is_locked, lock_reason } = req.body;

    if (id === req.user.id) {
      return res.status(400).json({
        success: false,
        message: 'Bạn không thể tự khóa tài khoản Admin của chính mình.',
      });
    }

    const supabase = getSupabaseClient();
    const { data: updated, error } = await supabase
      .from('users')
      .update({
        is_locked: Boolean(is_locked),
        lock_reason: Boolean(is_locked) ? (lock_reason || 'Vi phạm quy định cộng đồng') : null,
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;
    const { password_hash, ...safeUser } = updated;
    return res.json({
      success: true,
      message: Boolean(is_locked) ? 'Đã khóa tài khoản.' : 'Đã mở khóa tài khoản.',
      data: safeUser,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/admin/orders
 */
async function listAllOrders(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('orders')
      .select(`
        *,
        textbook:textbooks (id, title, price, image_urls),
        buyer:users!orders_buyer_id_fkey (id, full_name, email),
        seller:users!orders_seller_id_fkey (id, full_name, email, bank_name, bank_account_number, bank_account_name)
      `)
      .order('created_at', { ascending: false });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/admin/orders/:id/disburse
 * Admin xác nhận đã chuyển khoản 95% cho Người bán (lưu mã GD payout_tx_code)
 */
async function markOrderDisbursed(req, res, next) {
  try {
    const { id } = req.params;
    const { payout_tx_code } = req.body || {};
    const supabase = getSupabaseClient();

    const { data: order, error: findErr } = await supabase
      .from('orders')
      .select('*')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy đơn hàng.',
      });
    }

    if (order.payment_method !== 'payos' || order.order_status !== 'waiting_payout') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể giải ngân cho đơn PayOS ở trạng thái Chờ giải ngân (waiting_payout).',
      });
    }

    const totalAmount = Number(order.amount) || 0;
    const platform_fee =
      Number(order.platform_fee) > 0
        ? Number(order.platform_fee)
        : Math.round(totalAmount * 0.05);
    const seller_payout = Math.max(0, totalAmount - platform_fee);

    const { data: updated, error } = await supabase
      .from('orders')
      .update({
        order_status: 'completed',
        payout_status: 'disbursed',
        payment_status: 'paid',
        platform_fee,
        seller_payout,
        payout_tx_code: payout_tx_code ? payout_tx_code.trim() : null,
        disbursed_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await supabase
      .from('textbooks')
      .update({ status: 'sold' })
      .eq('id', order.textbook_id);

    await notifyUser(
      supabase,
      order.seller_id,
      'Đã giải ngân thành công!',
      `Admin đã chuyển ${seller_payout.toLocaleString('vi-VN')} đ cho bạn${payout_tx_code ? ` (Mã GD: ${payout_tx_code})` : ''}.`,
      'disbursed'
    );

    return res.json({
      success: true,
      message: 'Đã xác nhận giải ngân và hoàn tất đơn hàng.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/admin/orders/:id/remind-bank
 */
async function remindSellerBank(req, res, next) {
  try {
    const { id } = req.params;
    const supabase = getSupabaseClient();
    const { data: order, error } = await supabase
      .from('orders')
      .select('id, seller_id, amount')
      .eq('id', id)
      .maybeSingle();

    if (error) throw error;
    if (!order) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy đơn hàng.' });
    }

    await notifyUser(
      supabase,
      order.seller_id,
      'Nhắc cập nhật tài khoản nhận tiền',
      'Bạn có đơn hàng PayOS đang chờ giải ngân. Vui lòng cập nhật STK ngân hàng trong mục Cá nhân ngay nhé!',
      'warning'
    );

    return res.json({
      success: true,
      message: 'Đã gửi thông báo nhắc người bán cập nhật STK.',
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/admin/ban-recommendations
 * Lấy cả đề xuất chờ xử lý và lịch sử đã xử lý
 */
async function listBanRecommendations(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('reports')
      .select(`
        *,
        textbook:textbooks (id, title, seller_id, seller:users!textbooks_seller_id_fkey(id, full_name, email, is_locked)),
        reporter:users!reports_reporter_id_fkey (id, full_name)
      `)
      .in('status', ['ban_recommended', 'ban_approved', 'ban_rejected'])
      .order('created_at', { ascending: false });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/admin/ban-recommendations/:id/resolve
 * action: 'approve' (khóa tài khoản) | 'reject' (bác bỏ đề xuất)
 */
async function resolveBanRecommendation(req, res, next) {
  try {
    const { id } = req.params;
    const { action, note } = req.body || {};
    if (!['approve', 'reject'].includes(action)) {
      return res.status(400).json({
        success: false,
        message: 'Hành động phải là approve hoặc reject.',
      });
    }

    const supabase = getSupabaseClient();
    const { data: report, error: findErr } = await supabase
      .from('reports')
      .select('*, textbook:textbooks(id, title, seller_id)')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!report) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy đề xuất.' });
    }

    const nextStatus = action === 'approve' ? 'ban_approved' : 'ban_rejected';
    const { data: updated, error } = await supabase
      .from('reports')
      .update({
        status: nextStatus,
        resolved_by: req.user.id,
        moderator_note: note ? note.trim() : report.moderator_note,
        resolved_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    if (action === 'approve' && report.textbook?.seller_id) {
      await supabase
        .from('users')
        .update({
          is_locked: true,
          lock_reason: note ? note.trim() : report.reason,
        })
        .eq('id', report.textbook.seller_id);
    }

    return res.json({
      success: true,
      message:
        action === 'approve'
          ? 'Đã đồng ý và khóa tài khoản vi phạm.'
          : 'Đã bác bỏ đề xuất khóa tài khoản.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  getDashboardStats,
  listAllUsers,
  updateUserRole,
  toggleUserLock,
  listAllOrders,
  markOrderDisbursed,
  remindSellerBank,
  listBanRecommendations,
  resolveBanRecommendation,
};
