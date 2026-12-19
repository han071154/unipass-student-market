require('dotenv').config();
const bcrypt = require('bcryptjs');
const { getSupabaseClient } = require('./config/supabase');

async function seed() {
  const supabase = getSupabaseClient();
  const password_hash = await bcrypt.hash('123456', 10);

  const sampleUsers = [
    {
      full_name: 'Nguyễn Minh Tuấn',
      email: 'sinhvien1@unipass.edu.vn',
      password_hash,
      role: 'user',
      student_id: '2112345',
      university: 'ĐH Bách Khoa TP.HCM',
      rating_avg: 4.9,
      rating_count: 12,
    },
    {
      full_name: 'Trần Thảo Vy',
      email: 'sinhvien2@unipass.edu.vn',
      password_hash,
      role: 'user',
      student_id: '3122456',
      university: 'ĐH Kinh tế TP.HCM (UEH)',
      rating_avg: 4.8,
      rating_count: 8,
    },
    {
      full_name: 'Quản trị UniPass',
      email: 'admin@unipass.edu.vn',
      password_hash,
      role: 'admin',
      student_id: 'ADMIN01',
      university: 'ĐH Công nghệ Thông tin (UIT)',
      rating_avg: 5.0,
      rating_count: 5,
    },
  ];

  const userMap = {};
  for (const u of sampleUsers) {
    const { data: existing } = await supabase
      .from('users')
      .select('id, email')
      .eq('email', u.email)
      .maybeSingle();

    if (existing) {
      userMap[u.email] = existing.id;
    } else {
      const { data: created, error } = await supabase
        .from('users')
        .insert(u)
        .select('id, email')
        .single();
      if (error) throw error;
      userMap[u.email] = created.id;
    }
  }

  const { count: existingBooks } = await supabase
    .from('textbooks')
    .select('id', { count: 'exact', head: true });

  if ((existingBooks || 0) === 0) {
    const sampleProducts = [
      {
        seller_id: userMap['sinhvien1@unipass.edu.vn'],
        title: 'Giáo trình Giải tích 1 & 2 (ĐH Bách Khoa)',
        author: 'Nguyễn Đình Huy',
        subject: 'Giải tích',
        faculty: 'Khoa học Ứng dụng',
        university: 'ĐH Bách Khoa TP.HCM',
        category: 'textbook',
        listing_type: 'sell',
        condition_percent: 90,
        condition_label: 'Như mới',
        price: 45000,
        original_price: 95000,
        description:
          'Sách còn rất mới, không rách trang, có ghi chú công thức quan trọng bằng bút chì ở vài chương đầu.',
        image_urls: [
          'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=800',
          'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=800',
        ],
        campus_location: 'Cổng B ĐH Bách Khoa (Lý Thường Kiệt)',
      },
      {
        seller_id: userMap['sinhvien1@unipass.edu.vn'],
        title: 'Máy tính Casio fx-580VN X chính hãng',
        subject: 'Toán cao cấp',
        faculty: 'Kỹ thuật',
        university: 'ĐH Bách Khoa TP.HCM',
        category: 'electronics',
        listing_type: 'sell',
        condition_percent: 95,
        condition_label: 'Như mới',
        price: 380000,
        original_price: 680000,
        description:
          'Dùng kỹ qua 2 kỳ thi, pin còn khỏe, đầy đủ nắp trượt, cho kiểm tra tem chính hãng khi gặp.',
        image_urls: [
          'https://images.unsplash.com/photo-1587145820266-a5951ee6f620?w=800',
        ],
        campus_location: 'Thư viện trung tâm',
      },
      {
        seller_id: userMap['sinhvien2@unipass.edu.vn'],
        title: 'Giáo trình Kinh tế Vi mô & Vĩ mô (UEH)',
        author: 'N. Gregory Mankiw',
        subject: 'Kinh tế học',
        faculty: 'Kinh tế',
        university: 'ĐH Kinh tế TP.HCM (UEH)',
        category: 'textbook',
        listing_type: 'exchange',
        exchange_target: 'Giáo trình Nguyên lý Kế toán hoặc Marketing căn bản',
        condition_percent: 85,
        condition_label: 'Khá tốt',
        price: 0,
        description:
          'Mình học xong môn này nên muốn đổi lấy sách Nguyên lý Kế toán hoặc Marketing căn bản.',
        image_urls: [
          'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=800',
        ],
        campus_location: 'Cơ sở B UEH (Nguyễn Tri Phương)',
      },
      {
        seller_id: userMap['sinhvien2@unipass.edu.vn'],
        title: 'Đèn bàn học chống cận LED cảm ứng 3 chế độ',
        faculty: 'Chung',
        university: 'ĐH Kinh tế TP.HCM (UEH)',
        category: 'dorm',
        listing_type: 'sell',
        condition_percent: 90,
        condition_label: 'Như mới',
        price: 110000,
        original_price: 230000,
        description:
          'Đèn còn sáng đều, có 3 mức ánh sáng trắng/vàng, gập gọn tiện mang về KTX hoặc phòng trọ.',
        image_urls: [
          'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=800',
        ],
        campus_location: 'KTX Khu B ĐHQG',
      },
      {
        seller_id: userMap['sinhvien1@unipass.edu.vn'],
        title: 'Bộ thước kỹ thuật + Bảng vẽ A3',
        subject: 'Vẽ kỹ thuật',
        faculty: 'Cơ khí - Xây dựng',
        university: 'ĐH Bách Khoa TP.HCM',
        category: 'stationery',
        listing_type: 'sell',
        condition_percent: 80,
        condition_label: 'Khá tốt',
        price: 90000,
        original_price: 210000,
        description:
          'Đầy đủ bảng vẽ A3, thước T và compa, phù hợp cho sinh viên năm nhất học Vẽ kỹ thuật.',
        image_urls: [
          'https://images.unsplash.com/photo-1513542789411-b6a5d4f31634?w=800',
        ],
        campus_location: 'Tòa H1 ĐH Bách Khoa',
      },
      {
        seller_id: userMap['sinhvien2@unipass.edu.vn'],
        title: 'Bàn phím cơ Bluetooth Keychron K2 (Gateron Brown)',
        faculty: 'CNTT',
        university: 'ĐH Công nghệ Thông tin (UIT)',
        category: 'electronics',
        listing_type: 'sell',
        condition_percent: 88,
        condition_label: 'Khá tốt',
        price: 850000,
        original_price: 1650000,
        description:
          'Gõ êm, pin trâu, kết nối 3 thiết bị cùng lúc, còn hộp và cáp sạc Type-C.',
        image_urls: [
          'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=800',
        ],
        campus_location: 'Sảnh C UIT',
      },
    ];

    const { error: insertBookErr } = await supabase
      .from('textbooks')
      .insert(sampleProducts);
    if (insertBookErr) throw insertBookErr;
    console.log(`Đã thêm ${sampleProducts.length} sản phẩm mẫu.`);
  } else {
    console.log(`Bảng textbooks đã có ${existingBooks} sản phẩm, bỏ qua bước chèn sản phẩm.`);
  }

  console.log('Seed hoàn tất! Tài khoản mẫu (mật khẩu: 123456):');
  console.log('- sinhvien1@unipass.edu.vn');
  console.log('- sinhvien2@unipass.edu.vn');
  console.log('- admin@unipass.edu.vn');
}

seed().catch((err) => {
  console.error('Lỗi seed:', err);
  process.exit(1);
});
