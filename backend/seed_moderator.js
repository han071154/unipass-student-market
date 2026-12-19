require('dotenv').config();
const bcrypt = require('bcryptjs');
const { getSupabaseClient } = require('./config/supabase');

async function seedModerator() {
  const supabase = getSupabaseClient();
  const password_hash = await bcrypt.hash('123456', 10);

  // 1. Tạo hoặc cập nhật tài khoản Moderator mẫu
  const modEmail = 'mod@unipass.edu.vn';
  let { data: modUser, error: findModErr } = await supabase
    .from('users')
    .select('id, email')
    .eq('email', modEmail)
    .maybeSingle();

  if (findModErr) throw findModErr;

  if (!modUser) {
    const { data: created, error } = await supabase
      .from('users')
      .insert({
        full_name: 'Lê Hoàng Nam (CTV)',
        email: modEmail,
        password_hash,
        role: 'moderator',
        account_type: 'alumni',
        university: 'ĐH Khoa học Tự nhiên TP.HCM',
        area: 'Thủ Đức',
        moderator_area: 'Cụm ĐHQG & Bình Thạnh',
        is_verified: true,
        verification_status: 'verified',
        rating_avg: 4.9,
        rating_count: 15,
      })
      .select('id, email')
      .single();
    if (error) throw error;
    modUser = created;
    console.log('Đã tạo tài khoản Moderator:', modEmail);
  } else {
    const { error } = await supabase
      .from('users')
      .update({
        role: 'moderator',
        moderator_area: 'Cụm ĐHQG & Bình Thạnh',
        is_verified: true,
        verification_status: 'verified',
      })
      .eq('id', modUser.id);
    if (error) throw error;
    console.log('Đã cập nhật tài khoản Moderator:', modEmail);
  }

  // Lấy các user có sẵn để gắn bài đăng / báo cáo / xác thực
  const { data: users, error: usersErr } = await supabase
    .from('users')
    .select('id, email, full_name, account_type')
    .neq('role', 'admin');
  if (usersErr) throw usersErr;

  const sv1 = users.find((u) => u.email === 'sinhvien1@unipass.edu.vn') || users[0];
  const sv2 = users.find((u) => u.email === 'sinhvien2@unipass.edu.vn') || users[0];

  // Tạo thêm 1 user ngoài (general) nếu chưa có
  const generalEmail = 'ngoai@unipass.test';
  let generalUser = users.find((u) => u.email === generalEmail);
  if (!generalUser) {
    const { data: createdGen, error: genErr } = await supabase
      .from('users')
      .insert({
        full_name: 'Phạm Văn Hùng',
        email: generalEmail,
        password_hash,
        role: 'user',
        account_type: 'general',
        area: 'Bình Thạnh',
        phone: '0901234567',
        verification_status: 'pending',
        rating_avg: 4.5,
        rating_count: 2,
      })
      .select('id, email, full_name, account_type')
      .single();
    if (genErr) throw genErr;
    generalUser = createdGen;
  }

  // 2. Thêm bài đăng chờ kiểm duyệt (pending_approval)
  const { count: pendingPostCount } = await supabase
    .from('textbooks')
    .select('id', { count: 'exact', head: true })
    .eq('status', 'pending_approval');

  if ((pendingPostCount || 0) === 0) {
    const pendingPosts = [
      {
        seller_id: sv1.id,
        title: 'Giáo trình Xác suất Thống kê (bản in mới)',
        author: 'Đặng Hùng Thắng',
        subject: 'Xác suất thống kê',
        faculty: 'Toán - Tin',
        university: 'ĐH Bách Khoa TP.HCM',
        category: 'textbook',
        listing_type: 'sell',
        condition_percent: 92,
        condition_label: 'Như mới',
        price: 55000,
        original_price: 110000,
        description:
          'Sách mua học kỳ trước, còn mới nguyên không ghi chú bút mực. Giao dịch trực tiếp tại cổng Lý Thường Kiệt.',
        image_urls: [
          'https://images.unsplash.com/photo-1495446815901-a7297e633e8d?w=800',
        ],
        status: 'pending_approval',
        campus_location: 'Cổng B ĐH Bách Khoa',
      },
      {
        seller_id: generalUser.id,
        title: 'Bàn học gấp gọn gỗ MDF kèm kệ sách mini',
        faculty: 'Đồ gia dụng',
        area: 'Bình Thạnh',
        category: 'dorm',
        listing_type: 'sell',
        condition_percent: 85,
        condition_label: 'Khá tốt',
        price: 160000,
        original_price: 320000,
        description:
          'Mình chuyển trọ nên thanh lý bàn học gấp gọn còn chắc chắn. Giao dịch tại khu vực Bình Thạnh (gần Hàng Xanh).',
        image_urls: [
          'https://images.unsplash.com/photo-1518455027359-f3f8164ba6bd?w=800',
        ],
        status: 'pending_approval',
        campus_location: 'Ngã tư Hàng Xanh, Bình Thạnh',
      },
      {
        seller_id: sv2.id,
        title: 'Bộ đề thi TOEIC 650+ ETS 2024 (photo rõ nét)',
        subject: 'Tiếng Anh',
        faculty: 'Ngoại ngữ',
        university: 'ĐH Kinh tế TP.HCM (UEH)',
        category: 'textbook',
        listing_type: 'exchange',
        exchange_target: 'Sách Từ vựng IELTS hoặc đèn bàn học nhỏ',
        condition_percent: 88,
        condition_label: 'Khá tốt',
        price: 0,
        description:
          'Đủ cả Reading và Listening, chưa làm bài vào sách. Muốn đổi sang sách IELTS hoặc đèn bàn nhỏ.',
        image_urls: [
          'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?w=800',
        ],
        status: 'pending_approval',
        campus_location: 'Cơ sở B UEH',
      },
    ];

    const { error: postErr } = await supabase.from('textbooks').insert(pendingPosts);
    if (postErr) throw postErr;
    console.log(`Đã thêm ${pendingPosts.length} bài đăng chờ duyệt.`);
  } else {
    console.log(`Đã có sẵn ${pendingPostCount} bài chờ duyệt, bỏ qua.`);
  }

  // 3. Thêm báo cáo vi phạm (reports)
  const { count: pendingReportCount } = await supabase
    .from('reports')
    .select('id', { count: 'exact', head: true })
    .eq('status', 'pending');

  if ((pendingReportCount || 0) === 0) {
    const { data: availableBooks } = await supabase
      .from('textbooks')
      .select('id, title')
      .eq('status', 'available')
      .limit(2);

    if (availableBooks && availableBooks.length > 0) {
      const sampleReports = [
        {
          textbook_id: availableBooks[0].id,
          reporter_id: sv2.id,
          reason: 'Tin rác / Shop quảng cáo công nghiệp',
          details: 'Tài khoản này có dấu hiệu đăng hàng loạt sản phẩm thương mại mới 100%, không phải đồ cũ sinh viên.',
          status: 'pending',
        },
      ];
      if (availableBooks.length > 1) {
        sampleReports.push({
          textbook_id: availableBooks[1].id,
          reporter_id: generalUser.id,
          reason: 'Lừa đảo / Giá ảo',
          details: 'Nhắn tin hỏi mua thì người bán báo giá cao gấp đôi so với giá đăng trên bài.',
          status: 'pending',
        });
      }
      const { error: repErr } = await supabase.from('reports').insert(sampleReports);
      if (repErr) throw repErr;
      console.log(`Đã thêm ${sampleReports.length} báo cáo vi phạm.`);
    }
  } else {
    console.log(`Đã có sẵn ${pendingReportCount} báo cáo chờ xử lý, bỏ qua.`);
  }

  // 4. Thêm hồ sơ xác thực (verifications) cho cả 3 đối tượng
  const { count: pendingVerCount } = await supabase
    .from('verifications')
    .select('id', { count: 'exact', head: true })
    .eq('status', 'pending');

  if ((pendingVerCount || 0) === 0) {
    const sampleVerifications = [
      {
        user_id: sv1.id,
        account_type: 'student',
        document_url: 'https://images.unsplash.com/photo-1523050854058-8df90110c9f1?w=800',
        institution_or_area: 'ĐH Bách Khoa TP.HCM',
        status: 'pending',
      },
      {
        user_id: sv2.id,
        account_type: 'alumni',
        document_url: 'https://images.unsplash.com/photo-1562774053-701939374585?w=800',
        institution_or_area: 'ĐH Kinh tế TP.HCM (UEH)',
        status: 'pending',
      },
      {
        user_id: generalUser.id,
        account_type: 'general',
        document_url: 'https://images.unsplash.com/photo-1554224155-6726b3ff858f?w=800',
        institution_or_area: 'Bình Thạnh',
        status: 'pending',
      },
    ];

    const { error: verErr } = await supabase
      .from('verifications')
      .insert(sampleVerifications);
    if (verErr) throw verErr;
    console.log(`Đã thêm ${sampleVerifications.length} hồ sơ xác thực.`);
  } else {
    console.log(`Đã có sẵn ${pendingVerCount} hồ sơ xác thực chờ duyệt, bỏ qua.`);
  }

  console.log('\nHoàn tất seed dữ liệu Moderator!');
  console.log('Tài khoản Moderator:');
  console.log('- Email: mod@unipass.edu.vn');
  console.log('- Mật khẩu: 123456');
}

seedModerator().catch((err) => {
  console.error('Lỗi seedModerator:', err.message || err);
  process.exit(1);
});
