TRUNCATE log_reserva, reserva, sala_recurso, recurso, sala, usuario RESTART IDENTITY;

INSERT INTO sala (codigo, andar, centro, nome, capacidade) VALUES
('SALA-101', 1, 'CCET', 'Laboratorio de Informatica 1', 30),
('SALA-102', 1, 'CCET', 'Laboratorio de Informatica 2', 25),
('SALA-201', 2, 'CCET', 'Sala de Reunioes', 15),
('SALA-301', 3, 'CT', 'Auditorio Principal', 100),
('SALA-302', 3, 'CT', 'Sala de Estudos', 20);

INSERT INTO usuario
(matricula, nome, data_nasc, email, cargo, is_flamengo) VALUES
(6767676, 'Cabelo de Boneca', '1967-05-10', 'cabelo@chiquechique.br', 'Professor', TRUE),
(2023001, 'Joao Silva', '2002-05-10', 'joao@universidade.br', 'Aluno', TRUE),
(2023002, 'Maria Santos', '2001-08-15', 'maria@universidade.br', 'Aluno', FALSE),
(2023003, 'Pedro Oliveira', '2000-02-20', 'pedro@universidade.br', 'Aluno', TRUE),
(2023004, 'Ana Costa', '1999-11-30', 'ana@universidade.br', 'Professor', FALSE),
(2023005, 'Lucas Ferreira', '2003-04-12', 'lucas@universidade.br', 'Aluno', TRUE),
(2023006, 'Beatriz Souza', '2001-09-25', 'beatriz@universidade.br', 'Aluno', FALSE),
(2023007, 'Carlos Mendes', '1998-06-18', 'carlos@universidade.br', 'Tecnico', TRUE),
(2023008, 'Juliana Lima', '2002-12-05', 'juliana@universidade.br', 'Aluno', FALSE);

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

INSERT INTO reserva (matricula_usuario, cod_sala, data_reserva, hora_inicio, hora_fim, participantes, objetivo, reserva_status)
SELECT 2023001 + ((dia + h) % 8),
       s.codigo,
       CURRENT_DATE - dia,
       TIME '08:00' + (h * INTERVAL '2 hours'),
       TIME '10:00' + (h * INTERVAL '2 hours'),
       1 + FLOOR(RANDOM() * s.capacidade)::INT,
       (ARRAY['Aula', 'Monitoria', 'Palestra', 'Reuniao'])[1 + h],
       (CASE WHEN RANDOM() < 0.1 THEN 'CANCELADA' ELSE 'ATIVA' END)::status_reserva
FROM generate_series(1, 500) AS dia
CROSS JOIN generate_series(0, 3) AS h
CROSS JOIN sala s;

INSERT INTO reserva (matricula_usuario, cod_sala, data_reserva, hora_inicio, hora_fim, participantes, objetivo)
SELECT 2023000 + n,
       s.codigo,
       CURRENT_DATE + (7 * n),
       '14:00',
       '16:00',
       1 + FLOOR(RANDOM() * s.capacidade)::INT,
       'Reuniao'
FROM generate_series(1, 8) AS n
CROSS JOIN sala s
WHERE s.codigo = 'SALA-301';

REFRESH MATERIALIZED VIEW ocupacao_mensal;
