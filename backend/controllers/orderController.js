const PayOS = require('@payos/node');
const { getSupabaseClient } = require('../config/supabase');

function getPayOSClient() {
  const { PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY } = process.env;
  if (!PAYOS_CLIENT_ID || !PAYOS_API_KEY || !PAYOS_CHECKSUM_KEY) {
    return null;
  }
  return new PayOS(PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY);
}

/**
 * POST /api/orders
 * Chốt đơn (COD hoặc PayOS VietQR)
 */
async function createOrder(req, res, next) {
  try {
    const { textbook_id, payment_method = 'cod', meetup_location } = req.body;

    if (!textbook_id) {
      return res.status(400).json({
        success: false,
        message: 'Thiếu textbook_id.',
      });
    }

    if (!['cod', 'payos'].includes(payment_method)) {
      return res.status(400).json({
        success: false,
        message: 'Phương thức thanh toán phải là cod hoặc payos.',
      });
    }

    const supabase = getSupabaseClient();

    const { data: book, error: bookErr } = await supabase
      .from('textbooks')
      .select('*')
      .eq('id', textbook_id)
      .maybeSingle();

    if (bookErr) throw bookErr;
    if (!book) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy sách/sản phẩm.',
      });
    }

    if (book.status !== 'available') {
      return res.status(409).json({
        success: false,
        message: 'Sản phẩm đã được đặt hoặc đã bán.',
      });
    }

    if (book.seller_id === req.user.id) {
      return res.status(400).json({
        success: false,
        message: 'Bạn không thể tự đặt mua sản phẩm của chính mình.',
      });
    }

    let payos_order_code = null;
    let checkout_url = null;
    let qr_code = null;

    if (payment_method === 'payos') {
      payos_order_code = Number(`${Date.now()}`.slice(-9));
      const payos = getPayOSClient();
      const baseUrl = process.env.APP_BASE_URL || 'http://localhost:5000';

      if (payos && book.price > 0) {
        const paymentLink = await payos.createPaymentLink({
          orderCode: payos_order_code,
          amount: book.price,
          description: `UniPass #${payos_order_code}`.slice(0, 25),
          returnUrl: `${baseUrl}/api/orders/payos-return?status=success`,
          cancelUrl: `${baseUrl}/api/orders/payos-return?status=cancel`,
        });
        checkout_url = paymentLink.checkoutUrl;
        qr_code = paymentLink.qrCode;
      } else {
        // Fallback khi chưa cấu hình PayOS key ở môi trường local
        checkout_url = `${baseUrl}/mock-payos/${payos_order_code}`;
        qr_code = `MOCK_VIETQR_${payos_order_code}_${book.price}`;
      }
    }

    const platform_fee =
      payment_method === 'payos' ? Math.round(book.price * 0.05) : 0;
    const seller_payout = Math.max(0, book.price - platform_fee);

    const { data: order, error: orderErr } = await supabase
      .from('orders')
      .insert({
        textbook_id: book.id,
        buyer_id: req.user.id,
        seller_id: book.seller_id,
        amount: book.price,
        platform_fee,
        seller_payout,
        payment_method,
        payment_status: 'pending',
        payout_status: payment_method === 'payos' ? 'pending' : 'none',
        payos_order_code,
        checkout_url,
        qr_code,
        order_status: 'pending',
        meetup_location: meetup_location || book.campus_location || null,
      })
      .select('*')
      .single();

    if (orderErr) throw orderErr;

    // Khóa sản phẩm sang trạng thái reserved
    const { error: updateBookErr } = await supabase
      .from('textbooks')
      .update({ status: 'reserved' })
      .eq('id', book.id);

    if (updateBookErr) throw updateBookErr;

    return res.status(201).json({
      success: true,
      message: 'Đặt đơn thành công.',
      data: order,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/orders/payos-webhook
 * Nhận webhook xác nhận chuyển khoản từ PayOS
 */
async function handlePayOSWebhook(req, res, next) {
  try {
    const payos = getPayOSClient();
    let webhookData = req.body;

    if (payos) {
      webhookData = payos.verifyPaymentWebhookData(req.body);
    }

    const orderCode = webhookData?.orderCode || webhookData?.data?.orderCode;
    if (!orderCode) {
      return res.status(400).json({ success: false, message: 'Thiếu orderCode.' });
    }

    const supabase = getSupabaseClient();
    const { data: order, error } = await supabase
      .from('orders')
      .update({
        payment_status: 'paid',
        order_status: 'confirmed',
      })
      .eq('payos_order_code', orderCode)
      .select('*')
      .maybeSingle();

    if (error) throw error;

    return res.json({
      success: true,
      data: order,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/orders/:id/confirm-received
 * Người mua xác nhận đã nhận sách -> hoàn tất đơn & đánh dấu sách đã bán
 */
async function confirmReceived(req, res, next) {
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

    if (order.buyer_id !== req.user.id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Chỉ người mua mới có quyền xác nhận đã nhận sách.',
      });
    }

    if (order.order_status === 'cancelled') {
      return res.status(400).json({
        success: false,
        message: 'Đơn hàng đã bị hủy.',
      });
    }

    const { data: updatedOrder, error: updateErr } = await supabase
      .from('orders')
      .update({
        order_status: 'completed',
        payment_status: 'paid',
      })
      .eq('id', id)
      .select('*')
      .single();

    if (updateErr) throw updateErr;

    await supabase
      .from('textbooks')
      .update({ status: 'sold' })
      .eq('id', order.textbook_id);

    return res.json({
      success: true,
      message: 'Đã xác nhận nhận sách. Bạn có thể đánh giá người bán ngay bây giờ.',
      data: updatedOrder,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/orders/:id/cancel
 */
async function cancelOrder(req, res, next) {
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

    const isParticipant =
      order.buyer_id === req.user.id || order.seller_id === req.user.id;
    if (!isParticipant && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Bạn không có quyền hủy đơn hàng này.',
      });
    }

    if (order.order_status === 'completed') {
      return res.status(400).json({
        success: false,
        message: 'Không thể hủy đơn hàng đã hoàn tất.',
      });
    }

    const { data: updatedOrder, error: updateErr } = await supabase
      .from('orders')
      .update({ order_status: 'cancelled' })
      .eq('id', id)
      .select('*')
      .single();

    if (updateErr) throw updateErr;

    await supabase
      .from('textbooks')
      .update({ status: 'available' })
      .eq('id', order.textbook_id);

    return res.json({
      success: true,
      message: 'Đã hủy đơn hàng.',
      data: updatedOrder,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/orders/my
 */
async function getMyOrders(req, res, next) {
  try {
    const { role = 'all' } = req.query; // 'buyer' | 'seller' | 'all'
    const supabase = getSupabaseClient();

    let query = supabase
      .from('orders')
      .select(`
        *,
        textbook:textbooks (id, title, price, image_urls, status),
        buyer:users!orders_buyer_id_fkey (id, full_name, university, rating_avg),
        seller:users!orders_seller_id_fkey (id, full_name, university, rating_avg)
      `)
      .order('created_at', { ascending: false });

    if (role === 'buyer') {
      query = query.eq('buyer_id', req.user.id);
    } else if (role === 'seller') {
      query = query.eq('seller_id', req.user.id);
    } else {
      query = query.or(`buyer_id.eq.${req.user.id},seller_id.eq.${req.user.id}`);
    }

    const { data, error } = await query;
    if (error) throw error;

    return res.json({
      success: true,
      data: data || [],
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  createOrder,
  handlePayOSWebhook,
  confirmReceived,
  cancelOrder,
  getMyOrders,
};
