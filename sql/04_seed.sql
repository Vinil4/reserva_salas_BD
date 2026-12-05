TRUNCATE log_reserva, reserva, sala_recurso, recurso, sala, usuario RESTART IDENTITY;

INSERT INTO sala (codigo, andar, centro, nome, capacidade) VALUES
('SALA-101', 1, 'CCET', 'Laboratorio de Informatica 1', 30),
('SALA-102', 1, 'CCET', 'Laboratorio de Informatica 2', 25),
('SALA-201', 2, 'CCET', 'Sala de Reunioes', 15),
('SALA-301', 3, 'CT', 'Auditorio Principal', 100),
('SALA-302', 3, 'CT', 'Sala de Estudos', 20);

INSERT INTO usuario
(matricula, nome, data_nasc, email, cargo, is_flamengo) VALUES
(2023001, 'Joao Silva', '2002-05-10', 'joao@universidade.br', 'Aluno', TRUE),
(2023002, 'Maria Santos', '2001-08-15', 'maria@universidade.br', 'Aluna', FALSE),
(2023003, 'Pedro Oliveira', '2000-02-20', 'pedro@universidade.br', 'Aluno', TRUE),
(2023004, 'Ana Costa', '1999-11-30', 'ana@universidade.br', 'Professora', FALSE),
(2023005, 'Lucas Ferreira', '2003-04-12', 'lucas@universidade.br', 'Aluno', TRUE),
(2023006, 'Beatriz Souza', '2001-09-25', 'beatriz@universidade.br', 'Aluna', FALSE),
(2023007, 'Carlos Mendes', '1998-06-18', 'carlos@universidade.br', 'Tecnico', TRUE),
(2023008, 'Juliana Lima', '2002-12-05', 'juliana@universidade.br', 'Aluna', FALSE);

INSERT INTO recurso (nome, categoria) VALUES
('Computador', 'Informatica'),
('Projetor', 'Audiovisual'),
('Quadro Branco', 'Mobilia'),
('Ar Condicionado', 'Climatizacao'),
('Microfone', 'Audiovisual'),
('Cadeira', 'Mobilia'),
('Mesa', 'Mobilia'),
('Caixa de Som', 'Audiovisual'),
('Televisao', 'Audiovisual'),
('Roteador', 'Informatica');

INSERT INTO sala_recurso
(cod_sala, cod_recurso, quantidade, estado_conservacao) VALUES
('SALA-101', 1, 30, 'BOM'),
('SALA-101', 3, 1, 'BOM'),
('SALA-101', 4, 2, 'REGULAR'),
('SALA-102', 1, 25, 'BOM'),
('SALA-102', 2, 1, 'REGULAR'),
('SALA-102', 10, 1, 'BOM'),
('SALA-201', 2, 1, 'BOM'),
('SALA-201', 3, 1, 'BOM'),
('SALA-201', 4, 1, 'RUIM'),
('SALA-301', 2, 2, 'BOM'),
('SALA-301', 5, 4, 'BOM'),
('SALA-301', 6, 100, 'REGULAR'),
('SALA-301', 8, 2, 'BOM'),
('SALA-302', 6, 20, 'BOM'),
('SALA-302', 7, 10, 'REGULAR'),
('SALA-302', 9, 1, 'BOM');

INSERT INTO reserva
(matricula_usuario, cod_sala, data_reserva,
 hora_inicio, hora_fim, participantes, objetivo) VALUES

(2023001, 'SALA-101', CURRENT_DATE + 2,
 '08:00', '10:00', 20, 'Aula de programacao'),

(2023002, 'SALA-102', CURRENT_DATE + 2,
 '10:00', '12:00', 15, 'Projeto de pesquisa'),

(2023004, 'SALA-201', CURRENT_DATE + 2,
 '14:00', '16:00', 10, 'Reuniao academica'),

(2023003, 'SALA-101', CURRENT_DATE + 3,
 '09:00', '11:00', 25, 'Monitoria'),

(2023005, 'SALA-301', CURRENT_DATE + 3,
 '13:00', '17:00', 80, 'Palestra'),

(2023006, 'SALA-302', CURRENT_DATE + 4,
 '08:00', '09:30', 12, 'Grupo de estudos'),

(2023007, 'SALA-201', CURRENT_DATE + 4,
 '15:00', '17:00', 8, 'Reuniao tecnica'),

(2023008, 'SALA-102', CURRENT_DATE + 5,
 '10:00', '12:00', 20, 'Trabalho em grupo');

WITH salas_num AS (SELECT codigo, capacidade, (ROW_NUMBER() OVER (ORDER BY codigo) - 1)::INT AS sala_id FROM sala),
    usuarios_n AS (SELECT matricula, (ROW_NUMBER() OVER (ORDER BY matricula) - 1)::INT AS user_id FROM usuario),
    total_salas AS (SELECT COUNT(*)::INT AS quant FROM sala),
    total_usuarios AS (SELECT COUNT(*)::INT AS quant FROM usuario),
    agenda_base AS (SELECT i,
                        ((i - 1) / (ts.quant * 4))::INT AS offset_dias,
                        (((i - 1) % (ts.quant * 4)) / 4)::INT AS sala_id,
                        (((i - 1) % (ts.quant * 4)) % 4)::INT AS horario_id,
                        ((i - 1) % tu.quant)::INT AS user_id
                    FROM generate_series(1, 10000) AS i CROSS JOIN total_salas ts CROSS JOIN total_usuarios tu)

    INSERT INTO reserva (matricula_usuario, cod_sala, data_reserva, hora_inicio, hora_fim, participantes, objetivo, reserva_status)
    SELECT u.matricula,
           s.codigo,
           CURRENT_DATE - 1 - a.offset_dias,
           TIME '08:00' + a.horario_id * INTERVAL '2 hours',
           TIME '10:00' + a.horario_id * INTERVAL '2 hours',
           1 + FLOOR(RANDOM() * s.capacidade)::INT,
           (ARRAY['Aula de programacao', 'Projeto de pesquisa', 'Reuniao academica', 'Monitoria',
                  'Palestra', 'Grupo de estudos', 'Reuniao tecnica', 'Trabalho em grupo'])[1 + a.i % 8],
           (CASE WHEN a.i % 10 = 0 THEN 'CANCELADA' ELSE 'ATIVA' END)::status_reserva
    FROM agenda_base a
    JOIN salas_num s ON s.sala_id = a.sala_id
    JOIN usuarios_n u ON u.user_id = a.user_id;

WITH salas_num AS (SELECT codigo, capacidade, (ROW_NUMBER() OVER (ORDER BY codigo) - 1)::INT AS sala_id FROM sala),
    usuarios_n AS (SELECT matricula, (ROW_NUMBER() OVER (ORDER BY matricula) - 1)::INT AS user_id FROM usuario),
    total_salas AS (SELECT COUNT(*)::INT AS quant FROM sala),
    total_usuarios AS (SELECT COUNT(*)::INT AS quant FROM usuario),
    total_dias AS (SELECT ((DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '2 months')::DATE - CURRENT_DATE - 1) AS quant),
    agenda_futura AS (SELECT i,
                        ((i - 1) / (ts.quant * 4))::INT AS offset_dias,
                        (((i - 1) % (ts.quant * 4)) / 4)::INT AS sala_id,
                        (((i - 1) % (ts.quant * 4)) % 4)::INT AS horario_id
                    FROM total_salas ts CROSS JOIN total_dias td CROSS JOIN total_usuarios tu
                    CROSS JOIN generate_series(1, ts.quant * 4 * td.quant) AS i
                    WHERE i % ((ts.quant * 4 * td.quant) / (tu.quant * 2)) = 0),
    agenda_numerada AS (SELECT *, (ROW_NUMBER() OVER (ORDER BY i) - 1)::INT AS k FROM agenda_futura)
    INSERT INTO reserva (matricula_usuario, cod_sala, data_reserva, hora_inicio, hora_fim, participantes, objetivo, reserva_status)
    SELECT u.matricula,
           s.codigo,
           CURRENT_DATE + 1 + a.offset_dias,
           TIME '08:00' + a.horario_id * INTERVAL '2 hours',
           TIME '10:00' + a.horario_id * INTERVAL '2 hours',
           1 + FLOOR(RANDOM() * s.capacidade)::INT,
           (ARRAY['Aula de programacao', 'Projeto de pesquisa', 'Reuniao academica', 'Monitoria',
                  'Palestra', 'Grupo de estudos', 'Reuniao tecnica', 'Trabalho em grupo'])[1 + a.i % 8],
           'ATIVA'
    FROM agenda_numerada a
    JOIN salas_num s ON s.sala_id = a.sala_id
    JOIN usuarios_n u ON u.user_id = a.k / 2
    ON CONFLICT DO NOTHING;
