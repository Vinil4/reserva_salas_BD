DROP MATERIALIZED VIEW IF EXISTS ocupacao_mensal CASCADE;
DROP VIEW IF EXISTS v_agenda_dia CASCADE;
DROP VIEW IF EXISTS v_reservas_usuario CASCADE;

CREATE VIEW v_agenda_dia AS
SELECT
    r.cod_reserva as codigo_reserva,
    s.nome as sala,
    s.codigo as codigo_sala,
    r.data_reserva as data,
    r.hora_inicio as inicio,
    r.hora_fim as fim,
    r.objetivo as objetivo,
    u.nome as responsavel,
    r.participantes as participantes,
    r.reserva_status as status
FROM reserva r
JOIN usuario u ON u.matricula = r.matricula_usuario
JOIN sala s ON s.codigo = r.cod_sala
WHERE r.reserva_status = 'ATIVA';

CREATE VIEW v_reservas_usuario AS
SELECT
    u.nome as usuario,
    u.matricula as matricula,
    u.cargo as cargo,
    r.cod_reserva as codigo_reserva,
    s.nome as sala,
    s.codigo as codigo_sala,
    r.objetivo as objetivo,
    r.participantes as participantes,
    r.data_reserva as data,
    r.hora_inicio as inicio,
    r.hora_fim as fim,
    r.reserva_status as status
FROM reserva r
JOIN usuario u ON u.matricula = r.matricula_usuario
JOIN sala s ON s.codigo = r.cod_sala;

CREATE MATERIALIZED VIEW ocupacao_mensal AS
SELECT
    s.codigo as codigo,
    s.nome as sala,
    TRUNC(
        SUM(
            EXTRACT(EPOCH FROM (r.hora_fim - r.hora_inicio)) / 3600
        ),
        2
    ) as ocupacao_horas
FROM reserva r
JOIN sala s ON s.codigo = r.cod_sala
WHERE r.data_reserva >= DATE_TRUNC('month', NOW()) AND r.data_reserva < DATE_TRUNC('month', NOW()) + INTERVAL '1 month'
GROUP BY s.codigo, s.nome;
