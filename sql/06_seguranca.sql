\getenv senha DB_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_reservas') THEN
        CREATE ROLE app_reservas LOGIN;
    END IF;
END $$;

ALTER ROLE app_reservas PASSWORD :'senha';

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, app_reservas;
REVOKE EXECUTE ON ROUTINE criar_reserva, cancelar_reserva, taxa_ocupacao FROM PUBLIC;

ALTER PROCEDURE criar_reserva SECURITY DEFINER SET search_path = public;
ALTER PROCEDURE cancelar_reserva SECURITY DEFINER SET search_path = public;

GRANT USAGE ON SCHEMA public TO app_reservas;
GRANT SELECT ON v_salas, v_recursos_sala, v_agenda_dia, v_reservas_usuario, ocupacao_mensal TO app_reservas;
GRANT EXECUTE ON ROUTINE criar_reserva, cancelar_reserva, taxa_ocupacao TO app_reservas;
