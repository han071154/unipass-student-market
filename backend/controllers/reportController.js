const { getSupabaseClient } = require('../config/supabase');

/**
 * POST /api/reports
 * Thành viên báo cáo tin vi phạm
 */
async function createReport(req, res, next) {
  try {
    const { textbook_id, reason, details } = req.body;
    if (!textbook_id || !reason) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng chọn lý do báo cáo.',
      });
    }

    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('reports')
      .insert({
        textbook_id,
        reporter_id: req.user.id,
        reason: reason.trim(),
        details: details ? details.trim() : null,
        status: 'pending',
      })
      .select('*')
      .single();

    if (error) throw error;

    return res.status(201).json({
      success: true,
      message: 'Đã gửi báo cáo. Cộng tác viên kiểm duyệt sẽ xem xét sớm.',
      data,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = { createReport };
