# UniPass Student Market

Ứng dụng **Chợ trao đổi đồ cũ & giáo trình sinh viên** gồm:
- **Database (`database/`)**: PostgreSQL trên Supabase + Supabase Storage + Supabase Realtime.
- **Backend (`backend/`)**: Node.js + Express.js RESTful API (`JWT`, `bcryptjs`, `multer`, `@supabase/supabase-js`, `@google/generative-ai`, `@payos/node`).
- **Frontend (`frontend/`)**: Flutter + Dart (`dio`, `provider`, `supabase_flutter`, `image_picker`).

## Cấu trúc thư mục

```text
unipass-student-market/
├── database/
│   └── schema.sql
├── backend/
│   ├── config/
│   ├── controllers/
│   ├── middlewares/
│   ├── routes/
│   └── server.js
└── frontend/
    ├── lib/
    └── pubspec.yaml
```

## Hướng dẫn chạy nhanh

### 1. Database (Supabase)
1. Tạo project mới trên [Supabase](https://supabase.com).
2. Mở **SQL Editor** và chạy toàn bộ nội dung file `database/schema.sql`.
3. Vào **Storage**, tạo bucket tên `textbook-images` (chế độ **Public**).

### 2. Backend (Node.js + Express)
```bash
cd backend
npm install
cp .env.example .env   # Điền Supabase, JWT, Gemini, PayOS keys
npm run dev
```
Kiểm tra API hoạt động tại `http://localhost:5000/api/health`.

### 3. Frontend (Flutter)
1. Cập nhật `baseUrl` trong `frontend/lib/config/api_config.dart` và `supabaseUrl`/`supabaseAnonKey` trong `frontend/lib/config/supabase_config.dart`.
2. Chạy ứng dụng:
```bash
cd frontend
flutter pub get
flutter run
```
