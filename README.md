# reserva_salas_BD

## Instalar

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

## Banco de dados

```bash
docker compose up -d      # criar e iniciar
docker compose stop       # pausar
docker compose start      # iniciar de novo
docker compose down -v    # excluir (apaga os dados)
```

## Comandos do banco

```bash
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/01_schema.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/02_funcoes.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/03_views.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/04_seed.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/05_indices.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/06_seguranca.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/07_consultas.sql
for f in sql/0*.sql; do docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < "$f" || break; done
docker compose exec db psql -U app_reservas -d reserva_salas
```

## Demo

### Terminal 1 e Terminal 2

```bash
docker compose exec db psql -U app_reservas -d reserva_salas
```

### 1. Terminal 1

```sql
BEGIN;
CALL criar_reserva(2023001, 'SALA-101', CURRENT_DATE + 20, '16:00', '18:00', 5, 'Terminal 1');
```

### 2. Terminal 2

```sql
BEGIN;
CALL criar_reserva(2023002, 'SALA-101', CURRENT_DATE + 20, '16:00', '18:00', 5, 'Terminal 2');
```

### 3. Terminal 1

```sql
COMMIT;
```

### 4. Terminal 2

```sql
ROLLBACK;
```

## Interface

```bash
python main.py
```
