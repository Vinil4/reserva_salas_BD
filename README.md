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
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/01_schema.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/02_funcoes.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/03_views.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/04_seed.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/05_indices.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/06_seguranca.sql
docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < sql/07_consultas.sql
for f in sql/0*.sql; do docker compose exec -T db psql -U app_reservas -d reserva_salas -v ON_ERROR_STOP=1 < "$f" || break; done
```

## Interface

```bash
python main.py
```
