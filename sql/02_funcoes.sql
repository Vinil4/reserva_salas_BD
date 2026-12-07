CREATE OR REPLACE FUNCTION auditoria_func()
RETURNS TRIGGER
AS $$
DECLARE
    v_cod_reserva INTEGER;
    v_operacao VARCHAR(20);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_cod_reserva := OLD.cod_reserva;
    ELSE
        v_cod_reserva := NEW.cod_reserva;
    END IF;

    IF TG_OP = 'UPDATE' AND OLD.reserva_status = 'ATIVA' AND NEW.reserva_status = 'CANCELADA' THEN
        v_operacao := 'CANCELAMENTO';
    ELSE
        v_operacao := TG_OP;
    END IF;

	INSERT INTO log_reserva(cod_reserva, autor, operacao)
   	VALUES (v_cod_reserva , session_user, v_operacao);

    IF TG_OP = 'DELETE' THEN
    	RETURN OLD;
    ELSE
    	RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER auditoria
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
    v_capacidade INTEGER;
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

    IF NEW.reserva_status = 'ATIVA' THEN
        SELECT capacidade INTO v_capacidade FROM sala WHERE codigo = NEW.cod_sala;
        IF NEW.participantes > v_capacidade THEN
            RAISE EXCEPTION 'A sala % comporta no máximo % pessoas; a reserva pediu %.',
                NEW.cod_sala, v_capacidade, NEW.participantes;
        END IF;
    END IF;

    IF ( is_future_res = true AND can_make_future_res = false) THEN
        RAISE EXCEPTION 'Usuario % não pode ter mais de 3 reservas futuras', NEW.matricula_usuario;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER reg_negocio
BEFORE INSERT OR UPDATE
ON reserva
FOR EACH ROW
EXECUTE FUNCTION reg_func();

CREATE OR REPLACE PROCEDURE criar_reserva(IN p_matricula INTEGER, IN p_cod_sala VARCHAR(80), IN p_data DATE,
    IN p_hora_inicio TIME, IN p_hora_fim TIME, IN p_participantes INTEGER, IN p_objetivo VARCHAR(80), INOUT p_cod_reserva INTEGER DEFAULT NULL)
LANGUAGE PLPGSQL
AS $$
DECLARE
    v_sqlstate   TEXT;
    v_constraint TEXT;
    v_attr       TEXT;
BEGIN
    IF (p_data + p_hora_inicio) <= (now() AT TIME ZONE 'America/Sao_Paulo') THEN
        RAISE EXCEPTION 'Não é possível reservar no passado.';
    END IF;

    INSERT INTO reserva
    (matricula_usuario, cod_sala, data_reserva,
     hora_inicio, hora_fim, participantes, objetivo)
    VALUES (p_matricula, p_cod_sala, p_data, p_hora_inicio, p_hora_fim, p_participantes, p_objetivo) RETURNING cod_reserva INTO p_cod_reserva;

EXCEPTION
    WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_sqlstate   = RETURNED_SQLSTATE,
            v_constraint = CONSTRAINT_NAME,
            v_attr       = COLUMN_NAME;

        IF v_sqlstate = '23502' THEN -- NOT NULL
            RAISE EXCEPTION 'Valor % não foi informado', v_attr;
        ELSIF v_sqlstate = '23503' THEN -- FOREING KEY
            RAISE EXCEPTION 'A matricula ou o codigo da sala não está cadastrado no sistema';
        ELSIF v_constraint = 'chk_participantes_valido' THEN
            RAISE EXCEPTION 'É necessário ao menos UM participante';
        ELSIF v_constraint = 'chk_horario_valido' THEN
            RAISE EXCEPTION 'É necessário que o horario final seja depois do inicial';
        ELSIF v_constraint = 'chk_intervalo_reserva' THEN
            RAISE EXCEPTION 'Uma reserva não pode exceder 4 horas';
        ELSIF v_constraint = 'chk_reserva_hora' THEN
            RAISE EXCEPTION 'As salas só podem ser reservadas das 8:00 até as 18:00';
        ELSIF v_constraint = 'chk_reserva_conflito' THEN
            RAISE EXCEPTION 'Já há uma reserva nesse horário e nessa sala';
        ELSE
            RAISE;
        END IF;
END $$;

CREATE OR REPLACE FUNCTION taxa_ocupacao(p_sala VARCHAR(80), p_mes DATE)
RETURNS NUMERIC(5,2)
LANGUAGE PLPGSQL
AS $$
DECLARE
    taxa NUMERIC(5, 2);
    horas_dias CONSTANT INTEGER := 10;
    dias_mes INTEGER;
BEGIN
    dias_mes := DATE_PART('days',
        p_mes
        + '1 MONTH'::INTERVAL
        - '1 DAY'::INTERVAL
    );
    SELECT COALESCE((ocupacao_horas / (horas_dias * dias_mes)) * 100, 0) INTO taxa
    FROM ocupacao_mensal o
    WHERE o.codigo = p_sala AND o.mes = p_mes;

    RETURN taxa;
END $$;


CREATE OR REPLACE PROCEDURE cancelar_reserva(IN p_cod_reserva INTEGER, IN p_matricula INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_dono INTEGER;
    v_status status_reserva;
    v_inicio TIMESTAMP;
BEGIN
    SELECT matricula_usuario, reserva_status, data_reserva + hora_inicio
    INTO v_dono, v_status, v_inicio
    FROM reserva
    WHERE cod_reserva = p_cod_reserva
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'reserva % não existe', p_cod_reserva;
    END IF;
    IF v_dono <> p_matricula THEN
        RAISE EXCEPTION 'Só quem fez a reserva pode cancelar';
    END IF;
    IF v_status = 'CANCELADA' THEN
        RAISE EXCEPTION 'reserva % já está cancelada.', p_cod_reserva;
    END IF;
    IF v_inicio <= (now() AT TIME ZONE 'America/Sao_Paulo') THEN
        RAISE EXCEPTION 'Não é possível cancelar uma reserva que já passou.';
    END IF;
    UPDATE reserva SET reserva_status = 'CANCELADA' WHERE cod_reserva = p_cod_reserva;
END $$;
