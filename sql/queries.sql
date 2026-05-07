-- Use estas queries nos nodes PostgreSQL do workflow, se preferir montar manualmente.

-- 1. Registrar uma regra de categoria.
INSERT INTO expense_categories (chat_id, name)
VALUES ({{ $json.chat_id }}, '{{ $json.category }}')
ON CONFLICT DO NOTHING;

INSERT INTO category_rules (chat_id, keyword, category)
VALUES ({{ $json.chat_id }}, lower('{{ $json.keyword }}'), lower('{{ $json.category }}'))
ON CONFLICT (chat_id, keyword)
DO UPDATE SET category = EXCLUDED.category;

-- 2. Registrar gasto com categoria automática por regra manual ou heurística do parser.
WITH matched_rule AS (
  SELECT category
  FROM category_rules
  WHERE chat_id = {{ $json.chat_id }}
    AND lower('{{ $json.description }}') LIKE '%' || lower(keyword) || '%'
  ORDER BY length(keyword) DESC
  LIMIT 1
)
INSERT INTO expenses (chat_id, telegram_message_id, amount, description, category)
VALUES (
  {{ $json.chat_id }},
  {{ $json.message_id }},
  {{ $json.amount }},
  '{{ $json.description }}',
  COALESCE((SELECT category FROM matched_rule), '{{ $json.category }}', 'outros')
)
RETURNING amount, description, category, spent_at;

-- 3. Relatorio do mes atual.
SELECT
  category,
  SUM(amount)::numeric(12,2) AS total,
  COUNT(*) AS quantity
FROM expenses
WHERE chat_id = {{ $json.chat_id }}
  AND spent_at >= date_trunc('month', now())
GROUP BY category
ORDER BY total DESC;

-- 4. Ultimos 10 gastos.
SELECT amount, description, category, spent_at
FROM expenses
WHERE chat_id = {{ $json.chat_id }}
ORDER BY spent_at DESC
LIMIT 10;
