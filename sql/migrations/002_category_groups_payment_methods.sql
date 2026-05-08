CREATE TABLE IF NOT EXISTS category_groups (
  id BIGSERIAL PRIMARY KEY,
  chat_id BIGINT NOT NULL,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (chat_id, name)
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

ALTER TABLE expense_categories
  ADD COLUMN IF NOT EXISTS group_name TEXT NOT NULL DEFAULT 'outros';

ALTER TABLE category_rules
  ADD COLUMN IF NOT EXISTS category_group TEXT NOT NULL DEFAULT 'outros';

ALTER TABLE expenses
  ADD COLUMN IF NOT EXISTS category_group TEXT NOT NULL DEFAULT 'outros',
  ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'nao informado';

UPDATE expense_categories
SET group_name = name
WHERE group_name = 'outros'
  AND name <> 'outros';

UPDATE category_rules
SET category_group = category
WHERE category_group = 'outros'
  AND category <> 'outros';

UPDATE expenses
SET category_group = category
WHERE category_group = 'outros'
  AND category <> 'outros';

INSERT INTO category_groups (chat_id, name)
SELECT DISTINCT chat_id, category_group
FROM expenses
WHERE category_group IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO category_groups (chat_id, name)
SELECT DISTINCT chat_id, category_group
FROM category_rules
WHERE category_group IS NOT NULL
ON CONFLICT DO NOTHING;

INSERT INTO expense_categories (chat_id, name, group_name)
SELECT DISTINCT chat_id, category, category_group
FROM expenses
WHERE category IS NOT NULL
ON CONFLICT (chat_id, name)
DO UPDATE SET group_name = EXCLUDED.group_name;

INSERT INTO payment_methods (chat_id, name)
SELECT DISTINCT chat_id, payment_method
FROM expenses
WHERE payment_method IS NOT NULL
ON CONFLICT DO NOTHING;

CREATE INDEX IF NOT EXISTS idx_expenses_chat_category_group ON expenses (chat_id, category_group);
CREATE INDEX IF NOT EXISTS idx_expenses_chat_payment_method ON expenses (chat_id, payment_method);
CREATE INDEX IF NOT EXISTS idx_payment_rules_chat_keyword ON payment_rules (chat_id, keyword);
