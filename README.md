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

## Interface

```bash
python main.py
```
