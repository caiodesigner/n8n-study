CREATE TABLE IF NOT EXISTS category_groups (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, name)
);

CREATE TABLE IF NOT EXISTS expense_categories (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  name TEXT NOT NULL,
  group_name TEXT NOT NULL DEFAULT 'outros',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, name)
);

CREATE TABLE IF NOT EXISTS category_rules (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  keyword TEXT NOT NULL,
  category TEXT NOT NULL,
  category_group TEXT NOT NULL DEFAULT 'outros',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, keyword)
);

CREATE TABLE IF NOT EXISTS payment_methods (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, name)
);

CREATE TABLE IF NOT EXISTS payment_rules (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  keyword TEXT NOT NULL,
  payment_method TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, keyword)
);

CREATE TABLE IF NOT EXISTS expenses (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  telegram_message_id BIGINT,
  amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  description TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'outros',
  category_group TEXT NOT NULL DEFAULT 'outros',
  payment_method TEXT NOT NULL DEFAULT 'nao informado',
  spent_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_expenses_chat_spent_at ON expenses (chat_id, spent_at DESC);
CREATE INDEX IF NOT EXISTS idx_expenses_chat_category ON expenses (chat_id, category);
CREATE INDEX IF NOT EXISTS idx_expenses_chat_category_group ON expenses (chat_id, category_group);
CREATE INDEX IF NOT EXISTS idx_expenses_chat_payment_method ON expenses (chat_id, payment_method);
CREATE INDEX IF NOT EXISTS idx_category_rules_chat_keyword ON category_rules (chat_id, keyword);
CREATE INDEX IF NOT EXISTS idx_payment_rules_chat_keyword ON payment_rules (chat_id, keyword);
