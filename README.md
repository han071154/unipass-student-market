# 🎓 UniPass — Chợ Trao Đổi Đồ Cũ & Giáo Trình Sinh Viên

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-339933?style=for-the-badge&logo=nodedotjs&logoColor=white)
![Express.js](https://img.shields.io/badge/Express.js-000000?style=for-the-badge&logo=express&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)
![Gemini AI](https://img.shields.io/badge/Gemini_AI-8E75B2?style=for-the-badge&logo=googlegemini&logoColor=white)

**UniPass** là nền tảng di động kết nối **Sinh viên, Cựu sinh viên và Người dùng khu vực** mua bán, trao đổi giáo trình và đồ dùng cũ một cách an toàn. Hệ thống tích hợp **AI gợi ý giá & mô tả**, **Chat Realtime** và cơ chế **thanh toán giữ tiền hộ (Escrow) qua PayOS**.

---

## ✨ Tính năng nổi bật (Phân quyền 3 Role)

### 1. Thành viên (`User`: Sinh viên / Cựu SV / Cá nhân)

- **Chợ đồ cũ & Giáo trình:** Tìm kiếm, lọc đa điều kiện theo danh mục, trường đại học, khu vực (Quận/Huyện), độ mới và khoảng giá.
- **Đăng bán thông minh:** Tích hợp **Gemini AI** tự động gợi ý mức giá hợp lý và viết mô tả sản phẩm; hỗ trợ 2 hình thức _Bán_ hoặc _Trao đổi_.
- **Giao dịch an toàn (Escrow PayOS):** Thanh toán qua mã VietQR (PayOS), sàn giữ tiền hộ cho đến khi người mua xác nhận đã nhận hàng.
- **Chat Realtime & Uy tín:** Nhắn tin trực tiếp qua Supabase Realtime, lưu tin yêu thích, xác thực danh tính (Tick xanh) và đánh giá sao sau giao dịch.

### 2. Cộng tác viên kiểm duyệt (`Moderator`)

- **Kiểm duyệt bài đăng:** Duyệt hoặc từ chối bài đăng mới kèm lý do, chặn tin rác/quảng cáo công nghiệp.
- **Xác thực đa đối tượng:** Duyệt hồ sơ cấp huy hiệu cho Sinh viên, Cựu sinh viên và Cá nhân.
- **Xử lý báo cáo:** Kiểm tra và gỡ bỏ các bài đăng vi phạm do cộng đồng báo cáo.

### 3. Quản trị viên (`Admin`)

- **Dashboard tài chính:** Theo dõi doanh thu phí sàn (5%), tổng giá trị giao dịch (GMV) và số lượng người dùng/bài đăng.
- **Giải ngân PayOS:** Quản lý dòng tiền giữ hộ, đối soát phí sàn (5%) và xác nhận chuyển khoản (95%) về tài khoản ngân hàng của người bán.
- **Quản lý hệ thống:** Cấp/thu hồi quyền `Moderator`, khóa/mở khóa tài khoản vi phạm.

---

## 🛠️ Công nghệ sử dụng

| Thành phần              | Công nghệ / Thư viện                                                                |
| :---------------------- | :---------------------------------------------------------------------------------- |
| **Frontend (Mobile)**   | Flutter & Dart (`dio`, `provider`, `supabase_flutter`, `image_picker`)              |
| **Backend (REST API)**  | Node.js, Express.js (`jsonwebtoken`, `bcryptjs`, `multer`, `@supabase/supabase-js`) |
| **Database & Realtime** | Supabase (PostgreSQL, Supabase Storage, Supabase Realtime)                          |
| **Tích hợp mở rộng**    | Gemini API (`@google/generative-ai`), PayOS (`@payos/node`)                         |

---

## 📂 Cấu trúc thư mục (Monorepo)

```text
unipass-student-market/
├── database/
│   └── schema.sql            # Script khởi tạo bảng & dữ liệu mẫu trên Supabase
├── backend/                  # Node.js + Express RESTful API
│   ├── config/               # Cấu hình Supabase, Gemini, PayOS
│   ├── controllers/          # Xử lý logic nghiệp vụ
│   ├── middlewares/          # Xác thực JWT, phân quyền & upload ảnh
│   ├── routes/               # Định tuyến API endpoints
│   ├── .env.example          # Mẫu biến môi trường
│   └── server.js             # Entry point
└── frontend/                 # Ứng dụng Flutter
    ├── lib/
    │   ├── config/           # API URL, Supabase config, App Theme
    │   ├── models/           # Data models
    │   ├── providers/        # State management
    │   ├── screens/          # Giao diện theo 3 Role (User, Moderator, Admin)
    │   └── services/         # Gọi API & Chat Realtime
    └── pubspec.yaml
```


---

## 🚀 Trải nghiệm trực tuyến & Tài khoản Demo

- **Web Demo (GitHub Pages):** `https://han071154.github.io/unipass-student-market/`
- **Backend API (Render):** `https://unipass-student-market-api.onrender.com/api/health`
- **Tải file APK Android:** Vào mục **Releases** ở cột phải trên GitHub để tải bản `app-release.apk`.

| Vai trò | Email | Mật khẩu |
| :--- | :--- | :--- |
| **Sinh viên (`user`)** | `sinhvien1@unipass.edu.vn` | `123456` |
| **Người dùng ngoài (`general`)** | `ngoai@unipass.test` | `123456` |
| **Kiểm duyệt viên (`moderator`)** | `mod@unipass.edu.vn` | `123456` |
| **Quản trị viên (`admin`)** | `admin@unipass.edu.vn` | `123456` |

---

## 📱 Giao diện ứng dụng (Screenshots)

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

## 👤 Tác giả

**Phạm Ngọc Hân** — GitHub: [@han071154](https://github.com/han071154)
