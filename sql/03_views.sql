DROP MATERIALIZED VIEW IF EXISTS ocupacao_mensal CASCADE;
DROP VIEW IF EXISTS v_agenda_dia CASCADE;
DROP VIEW IF EXISTS v_reservas_usuario CASCADE;
DROP VIEW IF EXISTS v_salas CASCADE;
DROP VIEW IF EXISTS v_recursos_sala CASCADE;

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
    DATE_TRUNC('month', r.data_reserva)::DATE AS mes,
    TRUNC(
        SUM(
            EXTRACT(EPOCH FROM (r.hora_fim - r.hora_inicio)) / 3600
        ),
        2
    ) as ocupacao_horas,
    COUNT(*) AS reservas
FROM reserva r
JOIN sala s ON s.codigo = r.cod_sala
WHERE r.reserva_status = 'ATIVA'
GROUP BY DATE_TRUNC('month', r.data_reserva), s.codigo, s.nome;

CREATE VIEW v_salas AS
SELECT codigo, nome, centro, andar, capacidade
FROM sala;

CREATE VIEW v_recursos_sala AS
SELECT sr.cod_sala, r.cod_recurso, r.nome, r.categoria, sr.quantidade, sr.estado_conservacao
FROM sala_recurso sr
JOIN recurso r ON r.cod_recurso = sr.cod_recurso;
