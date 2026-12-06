-- LEMBRAR nas functions criar_reserva e editar_reserva, validar "não pode reservar no passado":
--   IF (p_data_reserva + p_hora_inicio) <= (now() AT TIME ZONE 'America/Sao_Paulo') THEN
--       RAISE EXCEPTION 'Não é possível reservar no passado.';
--   END IF;
-- Essa regra era o CHECK chk_data_valida (data_reserva >= CURRENT_DATE) do 01, retirado porque
--   o seed das 10 mil reservas precisa inserir reservas no passado, e o CHECK recusava todas;
--   o CHECK roda de novo em todo UPDATE: cancelar ou editar uma reserva de dias anteriores dava erro.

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
   	VALUES (v_cod_reserva , user, v_operacao);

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
    WHERE o.sala = p_sala AND o.mes = p_mes;

    RETURN taxa;
END $$;
