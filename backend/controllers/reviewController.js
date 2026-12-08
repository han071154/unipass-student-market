const { getSupabaseClient } = require('../config/supabase');

/**
 * POST /api/reviews
 * Đánh giá sao & độ uy tín người bán sau khi đơn hàng hoàn tất
 */
async function createReview(req, res, next) {
  try {
    const { order_id, rating, comment } = req.body;

    if (!order_id || rating === undefined) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng cung cấp order_id và số sao đánh giá (1-5).',
      });
    }

    const numericRating = parseInt(rating, 10);
    if (Number.isNaN(numericRating) || numericRating < 1 || numericRating > 5) {
      return res.status(400).json({
        success: false,
        message: 'Số sao đánh giá phải từ 1 đến 5.',
      });
    }

    const supabase = getSupabaseClient();

    const { data: order, error: orderErr } = await supabase
      .from('orders')
      .select('*')
      .eq('id', order_id)
      .maybeSingle();

    if (orderErr) throw orderErr;
    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy đơn hàng.',
      });
    }

    if (order.buyer_id !== req.user.id) {
      return res.status(403).json({
        success: false,
        message: 'Chỉ người mua của đơn hàng mới có thể đánh giá.',
      });
    }

    if (order.order_status !== 'completed') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể đánh giá sau khi đã xác nhận nhận sách.',
      });
    }

    const { data: review, error: insertErr } = await supabase
      .from('reviews')
      .insert({
        order_id,
        reviewer_id: req.user.id,
        reviewee_id: order.seller_id,
        rating: numericRating,
        comment: comment ? comment.trim() : null,
      })
      .select('*')
      .single();

    if (insertErr) {
      if (insertErr.code === '23505') {
        return res.status(409).json({
          success: false,
          message: 'Bạn đã đánh giá đơn hàng này rồi.',
        });
      }
      throw insertErr;
    }

    return res.status(201).json({
      success: true,
      message: 'Cảm ơn bạn đã đánh giá!',
      data: review,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/reviews/user/:userId
 */
async function getUserReviews(req, res, next) {
  try {
    const { userId } = req.params;
    const supabase = getSupabaseClient();

    const { data: user, error: userErr } = await supabase
      .from('users')
      .select('id, full_name, university, avatar_url, rating_avg, rating_count')
      .eq('id', userId)
      .maybeSingle();

    if (userErr) throw userErr;
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy người dùng.',
      });
    }

    const { data: reviews, error: revErr } = await supabase
      .from('reviews')
      .select(`
        *,
        reviewer:users!reviews_reviewer_id_fkey (id, full_name, avatar_url)
      `)
      .eq('reviewee_id', userId)
      .order('created_at', { ascending: false });

    if (revErr) throw revErr;

    return res.json({
      success: true,
      data: {
        user,
        reviews: reviews || [],
      },
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  createReview,
  getUserReviews,
};
