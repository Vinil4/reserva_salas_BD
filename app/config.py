import os

from dotenv import load_dotenv

load_dotenv()

DB_HOST: str = os.getenv("DB_HOST", "localhost")
DB_PORT: int = int(os.getenv("DB_PORT", "5432"))
DB_NAME: str = os.getenv("DB_NAME", "reserva_salas")
DB_USER: str = os.getenv("DB_USER", "app_reservas")
DB_PASSWORD: str = os.getenv("DB_PASSWORD", "")
APP_TIMEZONE: str = os.getenv("APP_TIMEZONE", "America/Sao_Paulo")
