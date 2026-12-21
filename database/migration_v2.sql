-- ============================================================================
-- UniPass Student Market - Migration v2 (Chạy trong Supabase SQL Editor)
-- An toàn khi chạy trên database đã có dữ liệu v1
-- ============================================================================

-- 1. USERS: 3 Roles, account_type, area, phone, verification, lock
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('user', 'moderator', 'admin'));

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS account_type TEXT NOT NULL DEFAULT 'student',
  ADD COLUMN IF NOT EXISTS area TEXT,
  ADD COLUMN IF NOT EXISTS phone TEXT,
  ADD COLUMN IF NOT EXISTS is_verified BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS verification_status TEXT NOT NULL DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS moderator_area TEXT,
  ADD COLUMN IF NOT EXISTS is_locked BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS lock_reason TEXT,
  ADD COLUMN IF NOT EXISTS bank_name TEXT,
  ADD COLUMN IF NOT EXISTS bank_account_number TEXT,
  ADD COLUMN IF NOT EXISTS bank_account_name TEXT;

ALTER TABLE users DROP CONSTRAINT IF EXISTS users_account_type_check;
ALTER TABLE users ADD CONSTRAINT users_account_type_check CHECK (account_type IN ('student', 'alumni', 'general'));

-- 2. TEXTBOOKS: area, approval status, reject_reason
ALTER TABLE textbooks
  ADD COLUMN IF NOT EXISTS area TEXT,
  ADD COLUMN IF NOT EXISTS reject_reason TEXT,
  ADD COLUMN IF NOT EXISTS approved_by UUID REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS approved_at TIMESTAMPTZ;

ALTER TABLE textbooks DROP CONSTRAINT IF EXISTS textbooks_status_check;
ALTER TABLE textbooks ADD CONSTRAINT textbooks_status_check
  CHECK (status IN ('pending_approval', 'available', 'reserved', 'sold', 'rejected', 'removed'));

-- 3. ORDERS: 5-state PayOS Escrow lifecycle
ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS platform_fee INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS seller_payout INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS payout_status TEXT NOT NULL DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS payout_tx_code TEXT,
  ADD COLUMN IF NOT EXISTS disbursed_at TIMESTAMPTZ;

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_order_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_order_status_check
  CHECK (order_status IN ('pending_payment', 'paid_escrow', 'waiting_payout', 'disputed', 'pending', 'confirmed', 'completed', 'cancelled'));

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_payment_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_payment_status_check
  CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded'));

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_payout_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_payout_status_check
  CHECK (payout_status IN ('none', 'pending', 'waiting_payout', 'disbursed'));

-- Chỉnh sửa lại các đơn PayOS cũ bị tính sai phí 0đ khi đã thanh toán
UPDATE orders
SET
  platform_fee = ROUND(amount * 0.05),
  seller_payout = amount - ROUND(amount * 0.05)
WHERE payment_method = 'payos' AND (platform_fee = 0 OR seller_payout = 0) AND amount > 0;

-- 4. REVIEWS: Cho phép cả người mua và người bán đánh giá lẫn nhau
ALTER TABLE reviews DROP CONSTRAINT IF EXISTS reviews_order_id_key;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'reviews_order_reviewer_unique'
  ) THEN
    ALTER TABLE reviews ADD CONSTRAINT reviews_order_reviewer_unique UNIQUE (order_id, reviewer_id);
  END IF;
END $$;

-- 5. REPORTS
CREATE TABLE IF NOT EXISTS reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  textbook_id UUID NOT NULL REFERENCES textbooks(id) ON DELETE CASCADE,
  reporter_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  details TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'dismissed', 'removed', 'ban_recommended')),
  resolved_by UUID REFERENCES users(id) ON DELETE SET NULL,
  moderator_note TEXT,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. VERIFICATIONS
CREATE TABLE IF NOT EXISTS verifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  account_type TEXT NOT NULL CHECK (account_type IN ('student', 'alumni', 'general')),
  document_url TEXT NOT NULL,
  institution_or_area TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  reject_reason TEXT,
  reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'info',
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes & Grants
CREATE INDEX IF NOT EXISTS idx_users_role_type ON users (role, account_type);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders (order_status, payout_status);
CREATE INDEX IF NOT EXISTS idx_reports_status ON reports (status);
CREATE INDEX IF NOT EXISTS idx_verifications_status ON verifications (status);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications (user_id, created_at DESC);

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
