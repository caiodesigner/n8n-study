# n8n-study: controle de gastos pelo Telegram

Projeto simples e gratuito para estudar n8n: voce envia mensagens no Telegram com gastos, o n8n registra em um Postgres local e responde com resumo mensal quando voce pedir.

## O que tem aqui

- `docker-compose.yml`: sobe n8n Community Edition e Postgres local.
- `sql/init.sql`: cria as tabelas de gastos, categorias, grupos de categorias e formas de pagamento.
- `sql/migrations`: ajustes incrementais para bancos que ja existem.
- `workflows/telegram-gastos.workflow.json`: workflow importavel no n8n.
- `sql/queries.sql`: queries de referencia para ajustar ou montar os nodes manualmente.

## Como rodar

1. Crie o arquivo `.env`:

```bash
cp .env.example .env
```

2. Edite o `.env` e troque pelo menos:

```env
POSTGRES_PASSWORD=uma_senha_local
N8N_ENCRYPTION_KEY=uma_chave_grande_aleatoria
```

3. Suba os containers:

```bash
docker compose up -d
```

4. Abra o n8n:

```text
http://localhost:5678
```

Na primeira abertura, o n8n vai pedir para criar o usuario local.

## Publicar o workflow com Telegram

O Telegram precisa chamar o n8n por uma URL publica HTTPS. Como este projeto roda localmente, use o tunnel gratuito do Cloudflare que ja esta no `docker-compose.yml`.

1. Veja a URL publica gerada:

```bash
docker compose logs tunnel
```

Procure uma linha parecida com:

```text
https://alguma-coisa.trycloudflare.com
```

2. Copie essa URL e coloque no `.env`:

```env
WEBHOOK_URL=https://alguma-coisa.trycloudflare.com
```

3. Reinicie o n8n para ele usar essa URL:

```bash
docker compose up -d
```

4. No n8n, clique em `Publish` de novo.

Sempre que o container `tunnel` reiniciar, a URL `trycloudflare.com` pode mudar. Se mudar, atualize o `.env`, rode `docker compose up -d` e publique novamente.

## Criar o bot do Telegram

1. No Telegram, converse com `@BotFather`.
2. Envie `/newbot`.
3. Escolha nome e username do bot.
4. Copie o token gerado.

Esse token nao precisa entrar no `.env`; ele sera cadastrado como credencial dentro do n8n.

## Credenciais no n8n

Crie duas credenciais:

### Telegram

- Tipo: `Telegram API`
- Nome sugerido: `Telegram Bot`
- Access Token: token do `@BotFather`

### Postgres

- Tipo: `Postgres`
- Nome sugerido: `Postgres local`
- Host: `postgres`
- Database: mesmo valor de `POSTGRES_DB` no `.env`, por padrao `n8n`
- User: mesmo valor de `POSTGRES_USER`, por padrao `n8n`
- Password: valor de `POSTGRES_PASSWORD`
- Port: `5432`
- SSL: desativado

## Importar o workflow

1. No n8n, va em `Workflows`.
2. Clique em `Import from file`.
3. Selecione `workflows/telegram-gastos.workflow.json`.
4. Abra os nodes com aviso de credencial e escolha:
   - `Telegram Bot` nos nodes Telegram.
   - `Postgres local` nos nodes Postgres.
5. Salve e ative o workflow.

## Mensagens para testar

Registrar gastos:

```text
gasolina 80
mercado 132,50
gastei 45 no ifood
almoco 38,90
gastei 10 com gasolina no cartao de credito
gastei 50 no supermercado no pix
```

Voce tambem pode enviar audio/voz no Telegram dizendo algo como:

```text
gastei 80 reais com gasolina
mercado 132 reais e 50 centavos
```

O audio e transcrito localmente pelo servico `whisper`, sem API paga. O primeiro audio pode demorar porque o modelo e baixado e carregado. O modelo padrao e `tiny`, mais leve; para melhorar a qualidade, troque `ASR_MODEL=base` ou `ASR_MODEL=small` no `.env` e rode `docker compose up -d whisper`.

Criar regra manual de categoria/grupo:

```text
categoria ifood = alimentacao
categoria shell = transporte
categoria drogaria = saude
```

Nesse formato, a palavra antes do `=` vira a categoria e o texto depois do `=` vira o grupo. Exemplo: `categoria gasolina = transporte` faz com que gastos com gasolina aparecam como categoria `gasolina` dentro do grupo `transporte`.

Criar regra manual de forma de pagamento:

```text
pagamento credito = cartao de credito
pagamento debito = cartao de debito
pagamento dinheiro = dinheiro
```

Consultar:

```text
relatorio
relatorio pagamentos
relatorio categorias
relatorio cartao
relatorio alimentacao
ultimos
categorias
ajuda
```

## Como a categorizacao funciona

O workflow separa tres conceitos:

1. **Categoria**: o item do gasto, como `gasolina`, `supermercado`, `delivery`.
2. **Grupo de categoria**: o agrupamento da categoria, como `transporte`, `alimentacao`, `saude`.
3. **Forma de pagamento**: como voce pagou, como `cartao de credito`, `pix`, `dinheiro`.

O workflow tenta classificar em duas camadas:

1. Regras manuais na tabela `category_rules`, criadas por mensagem no Telegram.
2. Heuristicas simples no node `Parse Message`, como gasolina/posto para `transporte/gasolina`, ifood/almoco/jantar para `alimentacao/restaurante`, mercado/supermercado para `alimentacao/supermercado`.

As formas de pagamento tambem podem vir por heuristica ou por regras manuais em `payment_rules`.

Se nada bater, a categoria e o grupo viram `outros`, e o pagamento vira `nao informado`.

## Atualizar um banco que ja existe

Se voce ja tinha rodado a versao anterior do projeto, aplique a migration:

```bash
docker compose up -d postgres
docker compose exec -T postgres psql -U n8n -d n8n -f /sql/migrations/002_category_groups_payment_methods.sql
```

Depois importe novamente `workflows/telegram-gastos.workflow.json` no n8n, selecione as mesmas credenciais e publique o workflow.

## Audio no Telegram

Para habilitar audio, suba tambem o servico Whisper:

```bash
docker compose up -d whisper
```

No workflow atualizado, a rota e:

```text
Telegram Trigger -> Normalize Input -> Get Voice File -> Transcribe Audio -> Parse Message
```

Se voce ja tinha importado a versao antiga do workflow, importe novamente `workflows/telegram-gastos.workflow.json` ou adicione manualmente os nodes novos. Depois selecione a mesma credencial `Telegram Bot` no node `Get Voice File`.

## Ver dados direto no banco

```bash
docker compose exec postgres psql -U n8n -d n8n
```

Dentro do `psql`:

```sql
SELECT * FROM expenses ORDER BY spent_at DESC;
SELECT * FROM category_rules ORDER BY created_at DESC;
SELECT * FROM payment_rules ORDER BY created_at DESC;
```

## Observacoes

- O custo e zero usando n8n Community Edition local, Postgres local e Telegram Bot API.
- Para receber mensagens em producao fora do seu computador, voce precisaria hospedar o n8n ou expor sua maquina com HTTPS. Para estudo local, o modo polling do Telegram Trigger costuma ser suficiente.
- Se o import do workflow reclamar de versao de node, monte manualmente usando os nomes dos nodes e as queries de `sql/queries.sql`.
