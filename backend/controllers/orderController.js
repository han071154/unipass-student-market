const PayOS = require('@payos/node');
const { getSupabaseClient } = require('../config/supabase');

function getPayOSClient() {
  const { PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY } = process.env;
  if (!PAYOS_CLIENT_ID || !PAYOS_API_KEY || !PAYOS_CHECKSUM_KEY) {
    return null;
  }
  return new PayOS(PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY);
}

async function notifyUser(supabase, userId, title, body, type = 'info') {
  try {
    await supabase.from('notifications').insert({
      user_id: userId,
      title,
      body,
      type,
    });
  } catch (_) {
    // Không chặn luồng chính nếu bảng notifications chưa chạy migration
  }
}

/**
 * POST /api/orders
 * Vòng đời 5 trạng thái khép kín cho PayOS:
 * pending_payment -> paid_escrow -> waiting_payout -> completed | cancelled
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

    // Khóa bài nguyên tử (atomic) để tránh 2 người chốt cùng 1 món
    const { data: lockedBook, error: lockErr } = await supabase
      .from('textbooks')
      .update({ status: 'reserved' })
      .eq('id', book.id)
      .eq('status', 'available')
      .select('id')
      .maybeSingle();

    if (lockErr) throw lockErr;
    if (!lockedBook) {
      return res.status(409).json({
        success: false,
        message: 'Món này đang giao dịch với người khác.',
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
        checkout_url = `${baseUrl}/mock-payos/${payos_order_code}`;
        qr_code = `MOCK_VIETQR_${payos_order_code}_${book.price}`;
      }
    }

    // PayOS mới tạo -> pending_payment (chưa thu tiền, chưa tính phí/giữ hộ)
    const initialOrderStatus =
      payment_method === 'payos' ? 'pending_payment' : 'confirmed';

    const { data: order, error: orderErr } = await supabase
      .from('orders')
      .insert({
        textbook_id: book.id,
        buyer_id: req.user.id,
        seller_id: book.seller_id,
        amount: book.price,
        platform_fee: 0,
        seller_payout: 0,
        payment_method,
        payment_status: 'pending',
        payout_status: 'none',
        payos_order_code,
        checkout_url,
        qr_code,
        order_status: initialOrderStatus,
        meetup_location: meetup_location || book.campus_location || null,
      })
      .select('*')
      .single();

    if (orderErr) {
      // Mở lại bài nếu tạo đơn lỗi
      await supabase
        .from('textbooks')
        .update({ status: 'available' })
        .eq('id', book.id);
      throw orderErr;
    }

    if (payment_method === 'cod') {
      await notifyUser(
        supabase,
        book.seller_id,
        'Có đơn đặt mua COD mới',
        `Người mua đã đặt "${book.title}". Hãy hẹn gặp giao dịch nhé!`,
        'order'
      );
    }

    return res.status(201).json({
      success: true,
      message:
        payment_method === 'payos'
          ? 'Đã tạo đơn chờ thanh toán PayOS.'
          : 'Đặt đơn COD thành công.',
      data: order,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * Helper chuyển đơn PayOS từ pending_payment -> paid_escrow
 * và tính tự động platform_fee (5%) + seller_payout (95%)
 */
async function markOrderPaidEscrow(supabase, order) {
  const totalAmount = Number(order.amount) || 0;
  const platform_fee = Math.round(totalAmount * 0.05);
  const seller_payout = Math.max(0, totalAmount - platform_fee);

  const { data: updated, error } = await supabase
    .from('orders')
    .update({
      payment_status: 'paid',
      order_status: 'paid_escrow',
      payout_status: 'pending',
      platform_fee,
      seller_payout,
    })
    .eq('id', order.id)
    .select('*')
    .single();

  if (error) throw error;

  await notifyUser(
    supabase,
    order.seller_id,
    'Sàn đã giữ tiền hộ (PayOS)',
    `Đơn hàng ${totalAmount.toLocaleString('vi-VN')} đ đã thanh toán qua PayOS. Hãy hẹn giao hàng để nhận ${seller_payout.toLocaleString('vi-VN')} đ sau khi người mua xác nhận!`,
    'escrow'
  );

  return updated;
}

/**
 * POST /api/orders/payos-webhook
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
    const { data: order, error: findErr } = await supabase
      .from('orders')
      .select('*')
      .eq('payos_order_code', orderCode)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!order) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy đơn hàng.' });
    }

    const updated = await markOrderPaidEscrow(supabase, order);
    return res.json({ success: true, data: updated });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/orders/:id/check-payment (và /confirm-payment)
 * CHỈ đổi sang paid_escrow nếu đã được webhook PayOS xác minh chữ ký
 * HOẶC server truy vấn trực tiếp PayOS trả về trạng thái PAID.
 * Tuyệt đối không cho phép client tự xác nhận đã thanh toán khi chưa trả tiền.
 */
async function checkPaymentStatus(req, res, next) {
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
      return res.status(404).json({ success: false, message: 'Không tìm thấy đơn hàng.' });
    }

    const canAccess =
      order.buyer_id === req.user.id ||
      order.seller_id === req.user.id ||
      req.user.role === 'admin';
    if (!canAccess) {
      return res.status(403).json({
        success: false,
        message: 'Bạn không có quyền kiểm tra đơn hàng này.',
      });
    }

    if (order.payment_method !== 'payos') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ áp dụng kiểm tra cho đơn thanh toán PayOS.',
      });
    }

    if (order.payment_status === 'paid') {
      return res.json({
        success: true,
        paid: true,
        message: 'Đơn hàng đã thanh toán thành công (Sàn đang giữ hộ).',
        data: order,
      });
    }

    const payos = getPayOSClient();
    if (!payos || !order.payos_order_code) {
      return res.json({
        success: true,
        paid: false,
        message:
          'Chưa nhận được thanh toán. Hệ thống chỉ xác nhận khi webhook PayOS hoặc máy chủ PayOS báo PAID.',
        data: order,
      });
    }

    const info = await payos.getPaymentLinkInformation(order.payos_order_code);
    if (info && String(info.status).toUpperCase() === 'PAID') {
      const updated = await markOrderPaidEscrow(supabase, order);
      return res.json({
        success: true,
        paid: true,
        message: 'PayOS xác nhận đã thanh toán! Tiền đang được Sàn giữ hộ.',
        data: updated,
      });
    }

    return res.json({
      success: true,
      paid: false,
      message: 'Đơn hàng vẫn đang chờ thanh toán trên PayOS.',
      data: order,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/orders/:id/dispute
 * Người mua gửi khiếu nại -> giữ tiền tại Sàn, không chuyển sang hàng chờ giải ngân
 */
async function disputeOrder(req, res, next) {
  try {
    const { id } = req.params;
    const { reason } = req.body || {};
    const supabase = getSupabaseClient();

    const { data: order, error: findErr } = await supabase
      .from('orders')
      .select('*')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!order) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy đơn hàng.' });
    }

    if (order.buyer_id !== req.user.id) {
      return res.status(403).json({
        success: false,
        message: 'Chỉ người mua mới có thể gửi khiếu nại cho đơn này.',
      });
    }

    if (order.order_status !== 'paid_escrow' && order.order_status !== 'confirmed') {
      return res.status(400).json({
        success: false,
        message: 'Chỉ có thể khiếu nại khi đơn đang trong quá trình giao hàng.',
      });
    }

    const { data: updated, error } = await supabase
      .from('orders')
      .update({
        order_status: 'disputed',
        payout_status: 'none',
      })
      .eq('id', id)
      .select('*')
      .single();

    if (error) throw error;

    await notifyUser(
      supabase,
      order.seller_id,
      'Đơn hàng có khiếu nại',
      `Người mua đã gửi khiếu nại${reason ? `: ${reason}` : '.'} Tiền tạm thời được Sàn giữ lại để xử lý.`,
      'warning'
    );

    return res.json({
      success: true,
      message: 'Đã gửi khiếu nại. Sàn sẽ giữ tiền lại cho đến khi Admin giải quyết.',
      data: updated,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PATCH /api/orders/:id/confirm-received
 * PayOS: paid_escrow -> waiting_payout (chờ Admin giải ngân 95%)
 * COD: confirmed -> completed (đánh dấu sách đã bán)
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
        message: 'Chỉ người mua mới có quyền xác nhận đã nhận hàng.',
      });
    }

    if (order.order_status === 'cancelled') {
      return res.status(400).json({
        success: false,
        message: 'Đơn hàng đã bị hủy.',
      });
    }

    if (order.payment_method === 'payos') {
      if (order.order_status === 'pending_payment' || order.payment_status !== 'paid') {
        return res.status(400).json({
          success: false,
          message: 'Bạn chưa thanh toán đơn PayOS này. Vui lòng thanh toán trước khi xác nhận nhận hàng.',
        });
      }

      // Đảm bảo platform_fee và seller_payout luôn chính xác
      const totalAmount = Number(order.amount) || 0;
      const platform_fee =
        Number(order.platform_fee) > 0
          ? Number(order.platform_fee)
          : Math.round(totalAmount * 0.05);
      const seller_payout = Math.max(0, totalAmount - platform_fee);

      const { data: updatedOrder, error: updateErr } = await supabase
        .from('orders')
        .update({
          order_status: 'waiting_payout',
          payout_status: 'waiting_payout',
          platform_fee,
          seller_payout,
        })
        .eq('id', id)
        .select('*')
        .single();

      if (updateErr) throw updateErr;

      await notifyUser(
        supabase,
        order.seller_id,
        'Người mua đã nhận hàng!',
        `Đơn hàng đã chuyển sang trạng thái Chờ Admin giải ngân ${seller_payout.toLocaleString('vi-VN')} đ.`,
        'payout'
      );

      return res.json({
        success: true,
        message: 'Đã xác nhận nhận hàng! Đơn đã chuyển sang Admin giải ngân cho người bán.',
        data: updatedOrder,
      });
    }

    // COD flow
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
      message: 'Đã xác nhận nhận hàng! Hai bên có thể đánh giá nhau ngay bây giờ.',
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

    if (order.order_status === 'completed' || order.order_status === 'waiting_payout') {
      return res.status(400).json({
        success: false,
        message: 'Không thể hủy đơn hàng đã hoàn tất hoặc đang chờ giải ngân.',
      });
    }

    const nextPaymentStatus =
      order.payment_status === 'paid' ? 'refunded' : 'failed';

    const { data: updatedOrder, error: updateErr } = await supabase
      .from('orders')
      .update({
        order_status: 'cancelled',
        payment_status: nextPaymentStatus,
        payout_status: 'none',
      })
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
        buyer:users!orders_buyer_id_fkey (id, full_name, university, area, account_type, is_verified, rating_avg),
        seller:users!orders_seller_id_fkey (id, full_name, university, area, account_type, is_verified, rating_avg, bank_name, bank_account_number, bank_account_name)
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
  confirmPayment: checkPaymentStatus,
  checkPaymentStatus,
  confirmReceived,
  disputeOrder,
  cancelOrder,
  getMyOrders,
};
