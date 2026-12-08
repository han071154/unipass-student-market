const { getSupabaseClient, uploadImagesToStorage } = require('../config/supabase');

const SELLER_SELECT = `
  *,
  seller:users!textbooks_seller_id_fkey (
    id,
    full_name,
    university,
    avatar_url,
    rating_avg,
    rating_count
  )
`;

/**
 * GET /api/textbooks
 * Tìm kiếm & lọc đa điều kiện: q, category, faculty, subject, minPrice, maxPrice, minCondition, status, sort
 */
async function listTextbooks(req, res, next) {
  try {
    const {
      q,
      category,
      faculty,
      university,
      subject,
      minPrice,
      maxPrice,
      minCondition,
      status = 'available',
      sort = 'newest',
      page = 1,
      limit = 20,
    } = req.query;

    const supabase = getSupabaseClient();
    const pageNum = Math.max(1, parseInt(page, 10) || 1);
    const limitNum = Math.min(50, Math.max(1, parseInt(limit, 10) || 20));
    const from = (pageNum - 1) * limitNum;
    const to = from + limitNum - 1;

    let query = supabase
      .from('textbooks')
      .select(SELLER_SELECT, { count: 'exact' });

    if (status && status !== 'all') {
      query = query.eq('status', status);
    }
    if (category) {
      query = query.eq('category', category);
    }
    if (faculty) {
      query = query.ilike('faculty', `%${faculty.trim()}%`);
    }
    if (university) {
      query = query.ilike('university', `%${university.trim()}%`);
    }
    if (subject) {
      query = query.ilike('subject', `%${subject.trim()}%`);
    }
    if (minPrice !== undefined && minPrice !== '') {
      query = query.gte('price', Number(minPrice));
    }
    if (maxPrice !== undefined && maxPrice !== '') {
      query = query.lte('price', Number(maxPrice));
    }
    if (minCondition !== undefined && minCondition !== '') {
      query = query.gte('condition_percent', Number(minCondition));
    }
    if (q && q.trim()) {
      const term = q.trim();
      query = query.or(
        `title.ilike.%${term}%,author.ilike.%${term}%,subject.ilike.%${term}%,description.ilike.%${term}%`
      );
    }

    if (sort === 'price_asc') {
      query = query.order('price', { ascending: true });
    } else if (sort === 'price_desc') {
      query = query.order('price', { ascending: false });
    } else {
      query = query.order('created_at', { ascending: false });
    }

    const { data, error, count } = await query.range(from, to);
    if (error) throw error;

    return res.json({
      success: true,
      data: data || [],
      pagination: {
        page: pageNum,
        limit: limitNum,
        total: count || 0,
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/textbooks/my/posts
 */
async function getMyTextbooks(req, res, next) {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('textbooks')
      .select(SELLER_SELECT)
      .eq('seller_id', req.user.id)
      .order('created_at', { ascending: false });

    if (error) throw error;

    return res.json({
      success: true,
      data: data || [],
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/textbooks/:id
 */
async function getTextbookById(req, res, next) {
  try {
    const { id } = req.params;
    const supabase = getSupabaseClient();

    const { data, error } = await supabase
      .from('textbooks')
      .select(SELLER_SELECT)
      .eq('id', id)
      .maybeSingle();

    if (error) throw error;
    if (!data) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy bài đăng.',
      });
    }

    return res.json({
      success: true,
      data,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/textbooks
 */
async function createTextbook(req, res, next) {
  try {
    const {
      title,
      author,
      subject,
      faculty,
      university,
      category = 'textbook',
      listing_type = 'sell',
      exchange_target,
      condition_percent = 85,
      condition_label = 'Khá tốt',
      price = 0,
      original_price,
      description,
      campus_location,
    } = req.body;

    if (!title) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập tiêu đề sản phẩm.',
      });
    }

    if (listing_type === 'sell' && (price === undefined || price === '')) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập giá bán.',
      });
    }

    const numericPrice = listing_type === 'exchange' ? 0 : Number(price);
    if (Number.isNaN(numericPrice) || numericPrice < 0) {
      return res.status(400).json({
        success: false,
        message: 'Giá bán không hợp lệ.',
      });
    }

    let image_urls = [];
    if (req.files && req.files.length > 0) {
      image_urls = await uploadImagesToStorage(req.files, `user-${req.user.id}`);
    } else if (req.body.image_urls) {
      image_urls = Array.isArray(req.body.image_urls)
        ? req.body.image_urls
        : [req.body.image_urls];
    }

    const supabase = getSupabaseClient();
    const { data, error } = await supabase
      .from('textbooks')
      .insert({
        seller_id: req.user.id,
        title: title.trim(),
        author: author ? author.trim() : null,
        subject: subject ? subject.trim() : null,
        faculty: faculty ? faculty.trim() : null,
        university: university ? university.trim() : null,
        category,
        listing_type,
        exchange_target: exchange_target ? exchange_target.trim() : null,
        condition_percent: Number(condition_percent) || 85,
        condition_label: condition_label || 'Khá tốt',
        price: Math.round(numericPrice),
        original_price:
          original_price !== undefined && original_price !== ''
            ? Math.round(Number(original_price))
            : null,
        description: description ? description.trim() : null,
        image_urls,
        campus_location: campus_location ? campus_location.trim() : null,
        status: 'available',
      })
      .select(SELLER_SELECT)
      .single();

    if (error) throw error;

    return res.status(201).json({
      success: true,
      message: 'Đăng bài thành công.',
      data,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * PUT /api/textbooks/:id
 */
async function updateTextbook(req, res, next) {
  try {
    const { id } = req.params;
    const supabase = getSupabaseClient();

    const { data: existing, error: findErr } = await supabase
      .from('textbooks')
      .select('id, seller_id, image_urls')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!existing) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy bài đăng.',
      });
    }

    if (existing.seller_id !== req.user.id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Bạn không có quyền chỉnh sửa bài đăng này.',
      });
    }

    const allowedFields = [
      'title',
      'author',
      'subject',
      'faculty',
      'university',
      'category',
      'listing_type',
      'exchange_target',
      'condition_percent',
      'condition_label',
      'price',
      'original_price',
      'description',
      'status',
      'campus_location',
    ];

    const updates = {};
    for (const field of allowedFields) {
      if (req.body[field] !== undefined) {
        updates[field] = req.body[field];
      }
    }

    if (req.files && req.files.length > 0) {
      const newUrls = await uploadImagesToStorage(req.files, `user-${req.user.id}`);
      updates.image_urls = [...(existing.image_urls || []), ...newUrls];
    }

    const { data, error } = await supabase
      .from('textbooks')
      .update(updates)
      .eq('id', id)
      .select(SELLER_SELECT)
      .single();

    if (error) throw error;

    return res.json({
      success: true,
      message: 'Cập nhật bài đăng thành công.',
      data,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * DELETE /api/textbooks/:id
 */
async function deleteTextbook(req, res, next) {
  try {
    const { id } = req.params;
    const supabase = getSupabaseClient();

    const { data: existing, error: findErr } = await supabase
      .from('textbooks')
      .select('id, seller_id')
      .eq('id', id)
      .maybeSingle();

    if (findErr) throw findErr;
    if (!existing) {
      return res.status(404).json({
        success: false,
        message: 'Không tìm thấy bài đăng.',
      });
    }

    if (existing.seller_id !== req.user.id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Bạn không có quyền xóa bài đăng này.',
      });
    }

    const { error } = await supabase.from('textbooks').delete().eq('id', id);
    if (error) throw error;

    return res.json({
      success: true,
      message: 'Đã xóa bài đăng.',
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  listTextbooks,
  getMyTextbooks,
  getTextbookById,
  createTextbook,
  updateTextbook,
  deleteTextbook,
};
