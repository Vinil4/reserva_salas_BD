from datetime import date, time

import psycopg
from psycopg.rows import dict_row

from app import config
from app.erros import ErroBanco

_conexao: psycopg.Connection | None = None


def _conectar() -> psycopg.Connection:
    global _conexao
    if _conexao is None or _conexao.closed:
        _conexao = psycopg.connect(
            host=config.DB_HOST,
            port=config.DB_PORT,
            dbname=config.DB_NAME,
            user=config.DB_USER,
            password=config.DB_PASSWORD,
            row_factory=dict_row,
            autocommit=True,)
    return _conexao


def _executar(sql: str, parametros: tuple | dict = ()) -> list[dict]:
    try:
        conexao = _conectar()
        with conexao.cursor() as cur:
            cur.execute(sql, parametros)
            if cur.description is None:
                return []
            return cur.fetchall()
    except psycopg.Error as e:
        raise ErroBanco(e.diag.message_primary or str(e)) from e


def listar_salas() -> list[dict]:
    return _executar("SELECT * FROM v_salas ORDER BY codigo")


def recursos_sala(cod_sala: str) -> list[dict]:
    return _executar("SELECT * FROM v_recursos_sala WHERE cod_sala = %s ORDER BY nome", (cod_sala,))


def agenda_dia(cod_sala: str | None, dia: date) -> list[dict]:
    if cod_sala is None:
        return _executar("SELECT * FROM v_agenda_dia WHERE data = %s ORDER BY inicio, codigo_sala", (dia,))
    else:
        return _executar("SELECT * FROM v_agenda_dia WHERE data = %s AND codigo_sala = %s ORDER BY inicio", (dia, cod_sala))


def reservas_usuario(matricula: int) -> list[dict]:
    return _executar("SELECT * FROM v_reservas_usuario WHERE matricula = %s AND data >= CURRENT_DATE ORDER BY data, inicio", (matricula,))


def criar_reserva(matricula: int, cod_sala: str, data_reserva: date, hora_inicio: time, hora_fim: time, participantes: int, objetivo: str | None) -> int:
    linha = _executar("CALL criar_reserva(%s, %s, %s, %s, %s, %s, %s, NULL)", (matricula, cod_sala, data_reserva, hora_inicio, hora_fim, participantes, objetivo))
    return linha[0]["p_cod_reserva"]


def cancelar_reserva(cod_reserva: int, matricula: int) -> None:
    _executar("CALL cancelar_reserva(%s, %s)", (cod_reserva, matricula))


def ocupacao_mes(mes: date) -> list[dict]:
    return _executar("SELECT codigo, sala, reservas, ocupacao_horas, taxa_ocupacao(codigo, mes) AS taxa FROM ocupacao_mensal WHERE mes = %s",(mes,))

