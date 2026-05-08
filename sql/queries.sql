-- Use estas queries nos nodes PostgreSQL do workflow, se preferir montar manualmente.

-- 1. Registrar uma regra de categoria.
-- Exemplo no Telegram: categoria gasolina = transporte
WITH saved_group AS (
  INSERT INTO category_groups (chat_id, name)
  VALUES ({{ $json.chat_id }}, lower('{{ $json.category_group }}'))
  ON CONFLICT DO NOTHING
)
INSERT INTO category_rules (chat_id, keyword, category, category_group)
VALUES (
  {{ $json.chat_id }},
  lower('{{ $json.keyword }}'),
  lower('{{ $json.category }}'),
  lower('{{ $json.category_group }}')
)
ON CONFLICT (chat_id, keyword)
DO UPDATE SET
  category = EXCLUDED.category,
  category_group = EXCLUDED.category_group;

-- 2. Registrar uma regra de pagamento.
-- Exemplo no Telegram: pagamento credito = cartao de credito
WITH saved_payment AS (
  INSERT INTO payment_methods (chat_id, name)
  VALUES ({{ $json.chat_id }}, lower('{{ $json.payment_method }}'))
  ON CONFLICT DO NOTHING
)
INSERT INTO payment_rules (chat_id, keyword, payment_method)
VALUES (
  {{ $json.chat_id }},
  lower('{{ $json.keyword }}'),
  lower('{{ $json.payment_method }}')
)
ON CONFLICT (chat_id, keyword)
DO UPDATE SET payment_method = EXCLUDED.payment_method;

-- 3. Registrar gasto com categoria/grupo e pagamento automaticos.
WITH matched_category_rule AS (
  SELECT category, COALESCE(category_group, category, 'outros') AS category_group
  FROM category_rules
  WHERE chat_id = {{ $json.chat_id }}
    AND lower('{{ $json.description }}') LIKE '%' || lower(keyword) || '%'
  ORDER BY length(keyword) DESC
  LIMIT 1
), matched_payment_rule AS (
  SELECT payment_method
  FROM payment_rules
  WHERE chat_id = {{ $json.chat_id }}
    AND lower('{{ $json.payment_method }} {{ $json.description }}') LIKE '%' || lower(keyword) || '%'
  ORDER BY length(keyword) DESC
  LIMIT 1
), final_values AS (
  SELECT
    COALESCE((SELECT category FROM matched_category_rule), '{{ $json.category }}', 'outros') AS category,
    COALESCE((SELECT category_group FROM matched_category_rule), '{{ $json.category_group }}', 'outros') AS category_group,
    COALESCE((SELECT payment_method FROM matched_payment_rule), '{{ $json.payment_method }}', 'nao informado') AS payment_method
)
INSERT INTO expenses (chat_id, telegram_message_id, amount, description, category, category_group, payment_method)
SELECT
  {{ $json.chat_id }},
  {{ $json.message_id }},
  {{ $json.amount }},
  '{{ $json.description }}',
  category,
  category_group,
  payment_method
FROM final_values
RETURNING amount, description, category, category_group, payment_method, spent_at;

-- 4. Relatorio do mes atual por grupo de categoria.
SELECT
  COALESCE(category_group, category, 'outros') AS group_name,
  SUM(amount)::numeric(12,2) AS total,
  COUNT(*) AS quantity
FROM expenses
WHERE chat_id = {{ $json.chat_id }}
  AND spent_at >= date_trunc('month', now())
GROUP BY group_name
ORDER BY total DESC;

-- 5. Relatorio do mes atual por forma de pagamento.
SELECT
  COALESCE(payment_method, 'nao informado') AS payment_method,
  SUM(amount)::numeric(12,2) AS total,
  COUNT(*) AS quantity
FROM expenses
WHERE chat_id = {{ $json.chat_id }}
  AND spent_at >= date_trunc('month', now())
GROUP BY payment_method
ORDER BY total DESC;

-- 6. Ultimos 10 gastos.
SELECT amount, description, category, category_group, payment_method, spent_at
FROM expenses
WHERE chat_id = {{ $json.chat_id }}
ORDER BY spent_at DESC
LIMIT 10;
