const { getSupabaseClient } = require('../config/supabase');

async function notifyUser(supabase, userId, title, body, type = 'moderation') {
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
 * GET /api/moderator/stats
 */
async function getModeratorStats(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const todayStart = new Date();
    todayStart.setHours(0, 0, 0, 0);

    const [
      { count: pendingPosts },
      { count: pendingReports },
      { count: pendingVerifications },
      { count: approvedToday },
      { count: resolvedReports },
    ] = await Promise.all([
      supabase.from('textbooks').select('id', { count: 'exact', head: true }).eq('status', 'pending_approval'),
      supabase.from('reports').select('id', { count: 'exact', head: true }).eq('status', 'pending'),
      supabase.from('verifications').select('id', { count: 'exact', head: true }).eq('status', 'pending'),
      supabase.from('textbooks').select('id', { count: 'exact', head: true }).eq('approved_by', req.user.id).gte('approved_at', todayStart.toISOString()),
      supabase.from('reports').select('id', { count: 'exact', head: true }).eq('resolved_by', req.user.id),
    ]);

    return res.json({
      success: true,
      data: {
        pending_posts: pendingPosts || 0,
        pending_reports: pendingReports || 0,
        pending_verifications: pendingVerifications || 0,
        approved_today: approvedToday || 0,
        resolved_reports: resolvedReports || 0,
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/moderator/posts/pending
 */
async function listPendingPosts(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('textbooks')
      .select(`
        *,
        seller:users!textbooks_seller_id_fkey (id, full_name, account_type, university, area, is_verified, rating_avg)
      `)
      .eq('status', 'pending_approval')
      .order('created_at', { ascending: true });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/moderator/posts/:id/approve
 */
async function approvePost(req, res, next) {
  try {
    const { id } = req.params;
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('textbooks')
      .update({
        status: 'available',
        reject_reason: null,
        approved_by: req.user.id,
        approved_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await notifyUser(
      supabase,
      data.seller_id,
      'Bài đăng đã được duyệt!',
      `Tin "${data.title}" đã được hiển thị trên chợ UniPass.`,
      'approved'
    );

    return res.json({
      success: true,
      message: 'Đã duyệt bài đăng.',
      data,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/moderator/posts/:id/reject
 */
async function rejectPost(req, res, next) {
  try {
    const { id } = req.params;
    const { reason } = req.body;
    if (!reason || !reason.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập hoặc chọn lý do từ chối.',
      });
    }

    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('textbooks')
      .update({
        status: 'rejected',
        reject_reason: reason.trim(),
        approved_by: req.user.id,
        approved_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await notifyUser(
      supabase,
      data.seller_id,
      'Bài đăng bị từ chối',
      `Tin "${data.title}" bị từ chối. Lý do: ${reason.trim()}`,
      'rejected'
    );

    return res.json({
      success: true,
      message: 'Đã từ chối bài đăng.',
      data,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/moderator/reports
 */
async function listReports(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('reports')
      .select(`
        *,
        textbook:textbooks (id, title, price, status, image_urls, seller_id, university, area),
        reporter:users!reports_reporter_id_fkey (id, full_name, email)
      `)
      .order('created_at', { ascending: false });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/moderator/reports/:id/resolve
 * action: 'dismiss' | 'remove' | 'recommend_ban'
 */
async function resolveReport(req, res, next) {
  try {
    const { id } = req.params;
    const { action, note } = req.body;
    if (!['dismiss', 'remove', 'recommend_ban'].includes(action)) {
      return res.status(400).json({
        success: false,
        message: 'Hành động xử lý không hợp lệ.',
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
      return res.status(404).json({ success: false, message: 'Không tìm thấy báo cáo.' });
    }

    const nextStatus =
      action === 'dismiss'
        ? 'dismissed'
        : action === 'remove'
          ? 'removed'
          : 'ban_recommended';

    const { data: updated, error } = await supabase
      .from('reports')
      .update({
        status: nextStatus,
        resolved_by: req.user.id,
        moderator_note: note ? note.trim() : null,
        resolved_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    if ((action === 'remove' || action === 'recommend_ban') && report.textbook) {
      await supabase
        .from('textbooks')
        .update({
          status: 'removed',
          reject_reason: note || report.reason,
        })
        .eq('id', report.textbook.id);

      await notifyUser(
        supabase,
        report.textbook.seller_id,
        'Bài đăng đã bị gỡ',
        `Tin "${report.textbook.title}" đã bị gỡ do vi phạm (${report.reason}).`,
        'warning'
      );
    }

    return res.json({
      success: true,
      message:
        action === 'dismiss'
          ? 'Đã bỏ qua báo cáo.'
          : action === 'remove'
            ? 'Đã gỡ bài đăng vi phạm.'
            : 'Đã gỡ bài và gửi đề xuất Admin khóa tài khoản.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/moderator/verifications
 */
async function listVerifications(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('verifications')
      .select(`
        *,
        user:users!verifications_user_id_fkey (id, full_name, email, account_type, university, area, avatar_url)
      `)
      .order('created_at', { ascending: false });

    if (error) throw error;
    return res.json({ success: true, data: data || [] });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/moderator/verifications/:id/review
 * action: 'approve' | 'reject'
 */
async function reviewVerification(req, res, next) {
  try {
    const { id } = req.params;
    const { action, reason } = req.body;
    if (!['approve', 'reject'].includes(action)) {
      return res.status(400).json({ success: false, message: 'Hành động không hợp lệ.' });
    }

    const supabase = getSupabaseClient();
    const { data: ver, error: findErr } = await supabase
      .from('verifications')
      .select('*')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!ver) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy hồ sơ xác thực.' });
    }

    const nextStatus = action === 'approve' ? 'approved' : 'rejected';
    const { data: updated, error } = await supabase
      .from('verifications')
      .update({
        status: nextStatus,
        reject_reason: action === 'reject' ? (reason || 'Ảnh giấy tờ chưa rõ ràng.') : null,
        reviewed_by: req.user.id,
        reviewed_at: new Date().toISOString(),
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await supabase
      .from('users')
      .update({
        account_type: ver.account_type,
        is_verified: action === 'approve',
        verification_status: action === 'approve' ? 'verified' : 'rejected',
      })
      .eq('id', ver.user_id);

    await notifyUser(
      supabase,
      ver.user_id,
      action === 'approve' ? 'Đã cấp huy hiệu xác thực!' : 'Hồ sơ xác thực bị từ chối',
      action === 'approve'
        ? 'Tài khoản của bạn đã được xác thực và gắn huy hiệu tin cậy.'
        : `Hồ sơ bị từ chối. Lý do: ${reason || 'Ảnh giấy tờ chưa rõ ràng.'}`,
      'verification'
    );

    return res.json({
      success: true,
      message: action === 'approve' ? 'Đã chấp nhận và cấp huy hiệu!' : 'Đã từ chối hồ sơ xác thực.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  getModeratorStats,
  listPendingPosts,
  approvePost,
  rejectPost,
  listReports,
  resolveReport,
  listVerifications,
  reviewVerification,
};
