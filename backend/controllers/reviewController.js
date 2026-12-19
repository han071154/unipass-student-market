const { getSupabaseClient } = require('../config/supabase');

/**
 * POST /api/reviews
 * Cả người mua và người bán đều có thể đánh giá nhau sau khi đơn hàng completed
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

    const isBuyer = order.buyer_id === req.user.id;
    const isSeller = order.seller_id === req.user.id;
    if (!isBuyer && !isSeller) {
      return res.status(403).json({
        success: false,
        message: 'Chỉ người mua hoặc người bán của đơn hàng mới có thể đánh giá.',
      });
    }

    if (order.order_status !== 'completed') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể đánh giá sau khi đơn hàng đã hoàn tất.',
      });
    }

    const reviewee_id = isBuyer ? order.seller_id : order.buyer_id;

    const { data: review, error: insertErr } = await supabase
      .from('reviews')
      .insert({
        order_id,
        reviewer_id: req.user.id,
        reviewee_id,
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
      .select(
        'id, full_name, account_type, university, area, is_verified, avatar_url, rating_avg, rating_count'
      )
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
        reviewer:users!reviews_reviewer_id_fkey (id, full_name, account_type, is_verified, avatar_url)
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
