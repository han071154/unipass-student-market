<div align="center">

# UniPass — Student & Campus Marketplace

**Nền tảng di động & web trao đổi đồ cũ, giáo trình an toàn cho sinh viên, cựu sinh viên và cộng đồng khu vực.**

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Node.js](https://img.shields.io/badge/Node.js-339933?style=flat-square&logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![Express.js](https://img.shields.io/badge/Express.js-000000?style=flat-square&logo=express&logoColor=white)](https://expressjs.com)
[![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=flat-square&logo=supabase&logoColor=white)](https://supabase.com)
[![Gemini AI](https://img.shields.io/badge/Gemini_AI-8E75B2?style=flat-square&logo=googlegemini&logoColor=white)](https://ai.google.dev)
[![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub_Actions-2088FF?style=flat-square&logo=githubactions&logoColor=white)](https://github.com/features/actions)

[Web Demo](https://han071154.github.io/unipass-student-market/) · [API Health Check](https://unipass-student-market-api.onrender.com/api/health) · [Tải Android APK (Releases)](https://github.com/han071154/unipass-student-market/releases)

</div>

---

## Tổng quan

**UniPass** giải quyết bài toán mua bán và trao đổi giáo trình, đồ dùng sinh viên an toàn, minh bạch bằng mô hình **phân quyền 3 cấp (`User` / `Moderator` / `Admin`)**, kết hợp **xác thực đa đối tượng**, **gợi ý giá bằng Gemini AI**, **nhắn tin thời gian thực** và **thanh toán giữ tiền hộ (Escrow) qua PayOS**.

---

## Tính năng cốt lõi

### 1. Thành viên (`User`: Sinh viên · Cựu SV · Người dùng ngoài)
- **Khám phá & lọc thông minh:** Tìm kiếm theo tên sách, môn học; lọc đa điều kiện theo danh mục, trường đại học, khu vực (Quận/Huyện), độ mới và đối tượng đã xác thực.
- **Đăng bán & Trao đổi có AI hỗ trợ:** Chụp/chọn tối đa 4 ảnh, hỗ trợ hình thức _Bán_ hoặc _Trao đổi_, tích hợp **Gemini AI** gợi ý giá bán và viết mô tả.
- **Thanh toán an toàn (Escrow PayOS):** Vòng đời đơn hàng 5 trạng thái khép kín (`pending_payment` → `paid_escrow` → `waiting_payout` → `completed` / `cancelled`). Sàn giữ tiền hộ cho đến khi người mua xác nhận đã nhận hàng.
- **Tương tác & Uy tín:** Chat realtime qua Supabase, lưu tin yêu thích, gửi hồ sơ xác thực cấp huy hiệu, báo cáo tin vi phạm và đánh giá hai chiều sau giao dịch.

### 2. Cộng tác viên kiểm duyệt (`Moderator`)
- **Duyệt bài đăng:** Kiểm duyệt các bài ở trạng thái chờ duyệt (`pending_approval`), chấp nhận hiển thị hoặc từ chối kèm lý do.
- **Xử lý báo cáo vi phạm:** Bỏ qua, gỡ bài kèm cảnh cáo hoặc gỡ bài và đề xuất Admin khóa tài khoản.
- **Xác thực danh tính:** Xem ảnh giấy tờ phóng to và cấp huy hiệu tương ứng cho từng loại tài khoản (`student`, `alumni`, `general`).

### 3. Quản trị viên (`Admin`)
- **Dashboard tài chính:** Thống kê doanh thu phí sàn **5%**, tổng khối lượng giao dịch (GMV), biểu đồ đơn hàng 7 ngày gần nhất và khối cảnh báo cần xử lý ngay.
- **Đối soát & Giải ngân PayOS:** Quản lý 2 danh sách _Chờ giải ngân_ và _Đã giải ngân_, sao chép nhanh STK người bán, nhắc cập nhật STK và lưu mã giao dịch giải ngân (`payout_tx_code`).
- **Quản trị hệ thống:** Lọc bài đăng theo trạng thái; tìm kiếm, cấp/thu hồi quyền `Moderator` theo khu vực và khóa/mở khóa tài khoản vi phạm.

---

## Công nghệ sử dụng

| Tầng | Công nghệ / Thư viện |
| :--- | :--- |
| **Frontend (Mobile & Web)** | Flutter, Dart, `provider`, `dio`, `supabase_flutter`, `image_picker`, `google_sign_in`, `cached_network_image` |
| **Backend (REST API)** | Node.js, Express.js, `jsonwebtoken`, `bcryptjs`, `multer`, `@supabase/supabase-js` |
| **Database & Realtime** | Supabase (PostgreSQL, Storage, Realtime) |
| **AI & Thanh toán** | Google Gemini API (`@google/generative-ai`), PayOS VietQR (`@payos/node`) |
| **CI/CD & Hosting** | GitHub Actions, Render (Backend API), GitHub Pages (Flutter Web), GitHub Releases (APK) |

---

## Kiến trúc Monorepo

```text
unipass-student-market/
├── .github/workflows/        # CI/CD: analyze/test, deploy Web & build Release APK
├── database/
│   ├── schema.sql            # Schema PostgreSQL đầy đủ trên Supabase
│   └── migration_v2.sql      # Migration nâng cấp 3 Roles & Escrow PayOS
├── docs/images/              # Ảnh chụp màn hình giao diện Fresh Campus
├── backend/                  # Node.js + Express RESTful API
│   ├── config/               # Kết nối Supabase DB & Storage
│   ├── controllers/          # auth, textbook, order, review, report, moderator, admin, ai
│   ├── middlewares/          # Xác thực JWT, phân quyền Role & upload Multer
│   ├── routes/               # Định tuyến API endpoints
│   ├── .env.example          # Mẫu biến môi trường
│   └── server.js             # Entry point
├── frontend/                 # Ứng dụng Flutter (Android, iOS, Web, Windows)
│   ├── lib/
│   │   ├── config/           # API URL, Supabase config, Fresh Campus Theme (Light/Dark)
│   │   ├── models/           # User, Textbook, Order, Message
│   │   ├── providers/        # Auth, Textbook, Theme
│   │   ├── screens/          # auth, market, post, chat, profile, moderator, admin
│   │   ├── services/         # REST API & Supabase Realtime services
│   │   └── widgets/          # BookCard, StatusBadge, AccountBadge, RatingStars, ChatBubble
│   └── pubspec.yaml
└── render.yaml               # Blueprint triển khai Backend lên Render
```

---

## Cài đặt & Chạy local

### 1. Database (Supabase)
1. Tạo project mới trên [Supabase](https://supabase.com) và tạo Storage bucket **Public** tên `textbook-images`.
2. Chạy [database/schema.sql](database/schema.sql) trong **SQL Editor**.

### 2. Backend (Node.js)
```bash
cd backend
npm install
cp .env.example .env   # Điền Supabase, JWT, Google OAuth, Gemini, PayOS keys
npm run dev
```

### 3. Frontend (Flutter)
```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:5000/api
```

---

## Giao diện ứng dụng

<table>
  <tr>
    <th align="center" width="25%">Trang chủ Chợ</th>
    <th align="center" width="25%">Đăng bài & AI gợi ý</th>
    <th align="center" width="25%">Moderator</th>
    <th align="center" width="25%">Admin Control Center</th>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/market.jpg" alt="Trang chủ Chợ" width="200" /></td>
    <td align="center"><img src="docs/images/post-ai.png" alt="Đăng bài & AI gợi ý" width="200" /></td>
    <td align="center"><img src="docs/images/moderator.jpg" alt="Moderator" width="200" /></td>
    <td align="center"><img src="docs/images/admin.png" alt="Admin Control Center" width="200" /></td>
  </tr>
</table>

---

## Tác giả

**Phạm Ngọc Hân** — GitHub: [@han071154](https://github.com/han071154)
