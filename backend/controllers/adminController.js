const { getSupabaseClient } = require('../config/supabase');

/**
 * GET /api/admin/stats
 */
async function getDashboardStats(req, res, next) {
  try {
    const supabase = getSupabaseClient();

    const [
      { count: totalUsers, error: uErr },
      { count: totalBooks, error: bErr },
      { count: availableBooks, error: abErr },
      { data: orders, error: oErr },
    ] = await Promise.all([
      supabase.from('users').select('id', { count: 'exact', head: true }),
      supabase.from('textbooks').select('id', { count: 'exact', head: true }),
      supabase
        .from('textbooks')
        .select('id', { count: 'exact', head: true })
        .eq('status', 'available'),
      supabase.from('orders').select('amount, order_status'),
    ]);

    if (uErr) throw uErr;
    if (bErr) throw bErr;
    if (abErr) throw abErr;
    if (oErr) throw oErr;

    const allOrders = orders || [];
    const completedOrders = allOrders.filter(
      (o) => o.order_status === 'completed'
    );
    const totalRevenue = completedOrders.reduce(
      (sum, o) => sum + (Number(o.amount) || 0),
      0
    );

    const { data: fullOrders } = await supabase
      .from('orders')
      .select('platform_fee, payment_method, payment_status, order_status, payout_status');

    const payosPaidOrders = (fullOrders || []).filter(
      (o) => o.payment_method === 'payos' && o.payment_status === 'paid'
    );
    const totalPlatformFee = payosPaidOrders.reduce(
      (sum, o) => sum + (Number(o.platform_fee) || 0),
      0
    );
    const pendingPayoutsCount = payosPaidOrders.filter(
      (o) => o.order_status === 'completed' && o.payout_status === 'pending'
    ).length;

    return res.json({
      success: true,
      data: {
        total_users: totalUsers || 0,
        total_textbooks: totalBooks || 0,
        available_textbooks: availableBooks || 0,
        total_orders: allOrders.length,
        completed_orders: completedOrders.length,
        total_gmv: totalRevenue,
        total_platform_fee: totalPlatformFee,
        pending_payouts_count: pendingPayoutsCount,
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/admin/users
 */
async function listAllUsers(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('users')
      .select(
        'id, full_name, email, role, student_id, university, avatar_url, rating_avg, rating_count, created_at'
      )
      .order('created_at', { ascending: false });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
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
        textbook:textbooks (id, title, price),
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
 * Admin xác nhận đã chuyển tiền (95%) cho Người bán
 */
async function markOrderDisbursed(req, res, next) {
  try {
    const { id } = req.params;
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

    if (order.payment_method !== 'payos' || order.order_status !== 'completed') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể giải ngân cho đơn PayOS đã hoàn tất (người mua đã nhận sách).',
      });
    }

    const { data: updated, error } = await supabase
      .from('orders')
      .update({
        payout_status: 'disbursed',
        payment_status: 'paid',
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;
    return res.json({
      success: true,
      message: 'Đã xác nhận giải ngân cho người bán.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  getDashboardStats,
  listAllUsers,
  listAllOrders,
  markOrderDisbursed,
};
