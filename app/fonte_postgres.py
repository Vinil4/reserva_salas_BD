from datetime import date, time

import psycopg
from psycopg.rows import dict_row

from app import config
from app.erros import ErroBanco

_conexao: psycopg.Connection | None = None


def _conectar() -> psycopg.Connection:
    raise NotImplementedError


def _executar(sql: str, parametros: tuple | dict = ()) -> list[dict]:
    raise NotImplementedError


def listar_salas() -> list[dict]:
    raise NotImplementedError


def recursos_sala(cod_sala: int) -> list[dict]:
    raise NotImplementedError


def agenda_dia(cod_sala: int | None, dia: date) -> list[dict]:
    raise NotImplementedError


def reservas_usuario(matricula: int) -> list[dict]:
    raise NotImplementedError


def criar_reserva(matricula: int, cod_sala: int, data_reserva: date,
                  hora_inicio: time, hora_fim: time, participantes: int, finalidade: str | None) -> int:
    raise NotImplementedError


def editar_reserva(cod_reserva: int, matricula: int, cod_sala: int, data_reserva: date,
                   hora_inicio: time, hora_fim: time, participantes: int, finalidade: str | None) -> None:
    raise NotImplementedError


def cancelar_reserva(cod_reserva: int, matricula: int) -> None:
    raise NotImplementedError


def ocupacao_mes(mes: date) -> list[dict]:
    raise NotImplementedError
