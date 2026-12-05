DROP MATERIALIZED VIEW IF EXISTS ocupacao_mensal CASCADE;
DROP TABLE IF EXISTS log_reserva CASCADE;
DROP TABLE IF EXISTS reserva CASCADE;
DROP TABLE IF EXISTS sala_recurso CASCADE;
DROP TABLE IF EXISTS recurso CASCADE;
DROP TABLE IF EXISTS sala CASCADE;
DROP TABLE IF EXISTS usuario CASCADE;

CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE TYPE estado_conservacao_tipo AS ENUM ('BOM', 'REGULAR', 'RUIM');
CREATE TYPE status_reserva AS ENUM ('ATIVA', 'CANCELADA');

CREATE TABLE sala(
    codigo VARCHAR(80) NOT NULL PRIMARY KEY,
    andar INTEGER NOT NULL,
    centro VARCHAR(80) NOT NULL,
    nome VARCHAR(80) NOT NULL,
    capacidade INTEGER NOT NULL,

    CONSTRAINT chk_capacidade_valida CHECK (capacidade > 0),
    CONSTRAINT chk_nome_valido CHECK (trim(nome) <> ''),
    CONSTRAINT chk_codigo_valido CHECK (trim(codigo) <> ''),
    CONSTRAINT chk_centro_valido CHECK (trim(centro) <> ''),
    CONSTRAINT chk_sala_existe UNIQUE (centro, andar, nome)
);

CREATE TABLE usuario(
    matricula INTEGER NOT NULL PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    data_nasc DATE NOT NULL,
    email VARCHAR(255) NOT NULL,
    cargo VARCHAR(80) NOT NULL,
    is_flamengo BOOLEAN NOT NULL DEFAULT FALSE,
    
    CONSTRAINT chk_nome_valido CHECK (trim(nome) <> ''),
    CONSTRAINT chk_email_existe UNIQUE (email),
    CONSTRAINT chk_email_valido CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT chk_cargo_valido CHECK (trim(cargo) <> ''),
    CONSTRAINT chk_data_valida CHECK (data_nasc >= DATE '1900-01-01' AND data_nasc < CURRENT_DATE)
);

CREATE TABLE recurso(
    cod_recurso INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome VARCHAR(80) NOT NULL,
    categoria VARCHAR(40),

    CONSTRAINT chk_nome_valido CHECK (trim(nome) <> ''),
    CONSTRAINT recurso_nome_existe UNIQUE (nome)
);

CREATE TABLE sala_recurso(
    cod_sala VARCHAR(80) NOT NULL REFERENCES sala(codigo) ON DELETE CASCADE,
    cod_recurso INTEGER NOT NULL REFERENCES recurso(cod_recurso) ON DELETE CASCADE,
    quantidade INTEGER NOT NULL DEFAULT 1,
    estado_conservacao estado_conservacao_tipo NOT NULL DEFAULT 'BOM',

    CONSTRAINT sala_recurso_pk PRIMARY KEY (cod_sala, cod_recurso),
    CONSTRAINT chk_quantidade_valido CHECK (quantidade > 0)
);

CREATE TABLE reserva(
    cod_reserva INTEGER NOT NULL GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matricula_usuario INTEGER NOT NULL REFERENCES usuario(matricula) ON DELETE RESTRICT,
    cod_sala VARCHAR(80) NOT NULL REFERENCES sala(codigo) ON DELETE RESTRICT,
    data_reserva DATE NOT NULL DEFAULT CURRENT_DATE,
    hora_inicio TIME NOT NULL,
    hora_fim TIME NOT NULL,
    participantes INTEGER NOT NULL,
    objetivo VARCHAR(80),
    reserva_status status_reserva NOT NULL DEFAULT 'ATIVA',
    periodo tstzrange GENERATED ALWAYS AS (
        CASE WHEN hora_fim > hora_inicio THEN 
        tstzrange(
            (data_reserva + hora_inicio) AT TIME ZONE 'America/Sao_Paulo',
            (data_reserva + hora_fim) AT TIME ZONE 'America/Sao_Paulo'
        )
        END
    ) STORED,

    CONSTRAINT chk_participantes_valido CHECK (participantes > 0),
    CONSTRAINT chk_data_valida CHECK (data_reserva >= CURRENT_DATE),
    CONSTRAINT chk_horario_valido CHECK (hora_fim > hora_inicio),
    CONSTRAINT chk_intervalo_reserva CHECK (hora_fim - hora_inicio <= INTERVAL '4 hours'),
    CONSTRAINT chk_reserva_hora CHECK (hora_inicio >= '08:00' AND hora_fim <= '18:00'),
    CONSTRAINT chk_reserva_conflito EXCLUDE USING gist (
        cod_sala WITH =,
        periodo WITH &&
    ) WHERE (reserva_status = 'ATIVA')
);

CREATE TABLE log_reserva(
    cod_log INTEGER NOT NULL GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cod_reserva INTEGER NOT NULL REFERENCES reserva(cod_reserva) ON DELETE RESTRICT,
    autor VARCHAR(20) NOT NULL,
    operacao VARCHAR(6) NOT NULL,
    data_hora timestamptz NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION auditoria_func()
RETURNS TRIGGER
AS $$
DECLARE
    v_cod_reserva INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_cod_reserva := OLD.cod_reserva;
    ELSE
        v_cod_reserva := NEW.cod_reserva;
    END IF;

	INSERT INTO log_reserva(cod_reserva, autor, operacao)
   	VALUES (v_cod_reserva , user, TG_OP);

    IF TG_OP = 'DELETE' THEN
    	RETURN OLD;
    ELSE
    	RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER auditoria
AFTER INSERT OR UPDATE OR DELETE
ON reserva
FOR EACH ROW
EXECUTE FUNCTION auditoria_func();

CREATE OR REPLACE FUNCTION reg_func()
RETURNS TRIGGER
AS $$
DECLARE
    cod_reserva_upd INTEGER;
    is_future_res BOOLEAN;
    can_make_future_res BOOLEAN;
    used_matriculas INTEGER[];
BEGIN
    IF TG_OP = 'UPDATE' THEN
        cod_reserva_upd  := OLD.cod_reserva;
        used_matriculas := ARRAY[OLD.matricula_usuario, NEW.matricula_usuario];
    ELSE
        cod_reserva_upd := -1;
        used_matriculas := ARRAY[NEW.matricula_usuario];
    END IF;

    PERFORM 1
    FROM usuario
    WHERE matricula = ANY(used_matriculas)
    ORDER BY matricula
    FOR UPDATE;

    is_future_res := (NEW.data_reserva + NEW.hora_inicio) > (now() AT TIME ZONE 'America/Sao_Paulo');

    can_make_future_res := ( ( SELECT COUNT(*)
            FROM reserva
            WHERE matricula_usuario = NEW.matricula_usuario
                AND reserva_status <> 'CANCELADA'
                AND cod_reserva <> cod_reserva_upd
                AND (data_reserva + hora_inicio) > (now() AT TIME ZONE 'America/Sao_Paulo')
            ) < 3 ) ;

    IF ( is_future_res = true AND can_make_future_res = false) THEN
        RAISE EXCEPTION 'Usuario % não pode ter mais de 3 matriculas futuras', NEW.matricula_usuario;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER reg_negocio
BEFORE INSERT OR UPDATE
ON reserva
FOR EACH ROW
EXECUTE FUNCTION reg_func()
