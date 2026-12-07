DROP INDEX IF EXISTS reserva_matricula_id;
DROP INDEX IF EXISTS reserva_data_id;
ANALYZE reserva;

DO $$
BEGIN
    RAISE NOTICE 'listar reservas de um usuario e agenda de um dia antes do indice';
END $$;
EXPLAIN ANALYZE SELECT * FROM v_reservas_usuario WHERE matricula = 2023007 ORDER BY data, inicio;

EXPLAIN ANALYZE SELECT * FROM v_agenda_dia WHERE data = current_date - 6 ORDER BY inicio, codigo_sala;

CREATE INDEX reserva_matricula_id ON reserva(matricula_usuario);

CREATE INDEX reserva_data_id ON reserva(data_reserva);

DO $$
BEGIN
    RAISE NOTICE 'listar reservas de um usuario e agenda de um dia depois do indice';
END $$;
EXPLAIN ANALYZE SELECT * FROM v_reservas_usuario WHERE matricula = 2023007 ORDER BY data, inicio;

EXPLAIN ANALYZE SELECT * FROM v_agenda_dia WHERE data = current_date - 6 ORDER BY inicio, codigo_sala;
