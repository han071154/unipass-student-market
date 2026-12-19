-- ============================================================================
-- UniPass Student Market - PostgreSQL Schema for Supabase
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. USERS
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid (),
    full_name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    student_id TEXT,
    university TEXT,
    avatar_url TEXT,
    bank_name TEXT,
    bank_account_number TEXT,
    bank_account_name TEXT,
    rating_avg NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
    rating_count INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- 2. TEXTBOOKS & USED ITEMS
CREATE TABLE IF NOT EXISTS textbooks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  author TEXT,
  subject TEXT,
  faculty TEXT,
  university TEXT,
  category TEXT NOT NULL DEFAULT 'textbook' CHECK (category IN ('textbook', 'electronics', 'dorm', 'stationery', 'other')),
  listing_type TEXT NOT NULL DEFAULT 'sell' CHECK (listing_type IN ('sell', 'exchange')),
  exchange_target TEXT,
  condition_percent INTEGER NOT NULL DEFAULT 85 CHECK (condition_percent BETWEEN 1 AND 100),
  condition_label TEXT NOT NULL DEFAULT 'Khá tốt',
  price INTEGER NOT NULL CHECK (price >= 0),
  original_price INTEGER CHECK (original_price IS NULL OR original_price >= 0),
  description TEXT,
  image_urls TEXT[] NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'reserved', 'sold')),
  campus_location TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. ORDERS
CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid (),
    textbook_id UUID NOT NULL REFERENCES textbooks (id) ON DELETE CASCADE,
    buyer_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    seller_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    amount INTEGER NOT NULL CHECK (amount >= 0),
    platform_fee INTEGER NOT NULL DEFAULT 0 CHECK (platform_fee >= 0),
    seller_payout INTEGER NOT NULL DEFAULT 0 CHECK (seller_payout >= 0),
    payment_method TEXT NOT NULL DEFAULT 'cod' CHECK (
        payment_method IN ('cod', 'payos')
    ),
    payment_status TEXT NOT NULL DEFAULT 'pending' CHECK (
        payment_status IN ('pending', 'paid', 'failed')
    ),
    payout_status TEXT NOT NULL DEFAULT 'none' CHECK (
        payout_status IN ('none', 'pending', 'disbursed')
    ),
    payos_order_code BIGINT UNIQUE,
    checkout_url TEXT,
    qr_code TEXT,
    order_status TEXT NOT NULL DEFAULT 'pending' CHECK (
        order_status IN (
            'pending',
            'confirmed',
            'completed',
            'cancelled'
        )
    ),
    meetup_location TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. MESSAGES (Supabase Realtime Chat)
CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid (),
    room_id TEXT NOT NULL,
    sender_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    receiver_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    textbook_id UUID REFERENCES textbooks (id) ON DELETE SET NULL,
    content TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. REVIEWS
CREATE TABLE IF NOT EXISTS reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid (),
    order_id UUID UNIQUE NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
    reviewer_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- INDEXES
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_textbooks_status_category ON textbooks (status, category);

CREATE INDEX IF NOT EXISTS idx_textbooks_faculty ON textbooks (faculty);

CREATE INDEX IF NOT EXISTS idx_textbooks_price ON textbooks (price);

CREATE INDEX IF NOT EXISTS idx_textbooks_seller ON textbooks (seller_id);

CREATE INDEX IF NOT EXISTS idx_orders_buyer ON orders (buyer_id);

CREATE INDEX IF NOT EXISTS idx_orders_seller ON orders (seller_id);

CREATE INDEX IF NOT EXISTS idx_messages_room_created ON messages (room_id, created_at);

CREATE INDEX IF NOT EXISTS idx_reviews_reviewee ON reviews (reviewee_id);

-- ============================================================================
-- TRIGGERS: Auto-update user rating & order updated_at
-- ============================================================================
CREATE OR REPLACE FUNCTION update_user_rating_stats()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE users
  SET
    rating_avg = COALESCE((SELECT ROUND(AVG(rating)::numeric, 2) FROM reviews WHERE reviewee_id = NEW.reviewee_id), 0),
    rating_count = (SELECT COUNT(*) FROM reviews WHERE reviewee_id = NEW.reviewee_id)
  WHERE id = NEW.reviewee_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_update_user_rating ON reviews;

CREATE TRIGGER trg_update_user_rating
AFTER INSERT OR UPDATE ON reviews
FOR EACH ROW
EXECUTE FUNCTION update_user_rating_stats();

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_orders_updated_at ON orders;

CREATE TRIGGER trg_orders_updated_at
BEFORE UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- ============================================================================
-- PERMISSIONS & SUPABASE REALTIME NOTES
-- ============================================================================
-- Cấp quyền truy cập cho API Supabase (service_role, authenticated, anon)
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;

-- Bật Realtime cho bảng messages:
ALTER PUBLICATION supabase_realtime ADD TABLE messages;

-- Lưu ý:
-- 1. Tạo Storage Bucket tên "textbook-images" (Public) trong Supabase Dashboard -> Storage.
-- 2. Nếu bật RLS cho bảng messages, hãy tạo policy cho phép đọc/ghi theo nhu cầu app
--    (Backend dùng service_role key nên bỏ qua RLS, còn Flutter Realtime dùng anon key).