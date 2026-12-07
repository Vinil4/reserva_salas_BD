-- Quantidade de reservas ativas por cargo
SELECT u.cargo, COUNT(*) AS reservas
FROM reserva r
JOIN usuario u ON u.matricula = r.matricula_usuario
WHERE r.reserva_status = 'ATIVA'
GROUP BY u.cargo
ORDER BY reservas DESC;

-- Usuários que tem mais de 125 reservas canceladas 
SELECT matricula_usuario, COUNT(*) AS canceladas
FROM reserva
WHERE reserva_status = 'CANCELADA'
GROUP BY matricula_usuario
HAVING COUNT(*) > 125
ORDER BY canceladas DESC;

-- Salas com projetor
SELECT codigo, nome, capacidade
FROM sala
WHERE codigo IN (SELECT sr.cod_sala
FROM sala_recurso sr
JOIN recurso r ON r.cod_recurso = sr.cod_recurso
WHERE r.nome = 'Projetor');

-- Quantidade de reservas ativas por horario
WITH por_horario AS (
    SELECT hora_inicio, COUNT(*) AS reservas
    FROM reserva
    WHERE reserva_status = 'ATIVA'
    GROUP BY hora_inicio
)
SELECT hora_inicio, reservas
FROM por_horario
ORDER BY reservas DESC;

-- Ranqueia salas por ocupação
SELECT mes, sala, ocupacao_horas, RANK() OVER (PARTITION BY mes ORDER BY ocupacao_horas DESC) AS posicao
FROM ocupacao_mensal
ORDER BY mes DESC, posicao
LIMIT 10;
