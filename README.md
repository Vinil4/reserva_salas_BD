# reserva_salas_BD

## Instalar

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

## Banco de dados

```bash
docker compose up -d      # criar e iniciar
docker compose stop       # pausar
docker compose start      # iniciar de novo
docker compose down -v    # excluir (apaga os dados)
```

## Comandos do banco

```bash
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/01_schema.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/02_funcoes.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/03_views.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/04_seed.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/05_indices.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/06_seguranca.sql
docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < sql/07_consultas.sql
for f in sql/0*.sql; do docker compose exec -T db psql -U postgres -d reserva_salas -v ON_ERROR_STOP=1 < "$f" || break; done
docker compose exec db psql -U app_reservas -d reserva_salas
```

## Interface

```bash
python main.py
```
### Justificando terceira forma normal (3FN)
  1FN - Nenhuma tabela tem campo multivalorado, todos os campos das tabelas guardam somente 1 valor.
  2FN - Todos os campos que não fazem parte da chave primária dependem da chave inteira. A única tabela em que isso poderia gerar dúvida é a sala_recurso, por ter chave composta. Porém, quantidade e estado_conservacao dependem das duas chaves juntas, e o nome do recurso fica na tabela recurso.
  3FN -  Nenhum campo depende de outro que não seja chave. A tabela reserva guarda só a matrícula e o código da sala, sem copiar dados do usuário ou da sala, então é possível alterar uma sala sem mexer nas reservas.
  
## Testes

### Uso de Indicie

#### Sem usar Indicies

![ANA_1](tests/ANALYSE_1.jpeg)

#### Usando Indicies

![ANA_2](tests/ANALYSE_2.jpeg)

#### Conclusão 
Após a implementação dos índices, o EXPLAIN ANALYZE registrou um ganho de desempenho expressivo em termos percentuais, reduzindo o tempo de execução de 0.875 ms para 0.081 ms na segunda consulta. Embora essa diferença na casa dos milissegundos seja imperceptível na prática devido ao volume pequeno da tabela atual, o resultado valida a eficiência do índice, cuja discrepância visual e impacto real se tornam evidentes apenas em tabelas de grande escala.

### Acessos simultâneos 

#### Terminal 1 e Terminal 2

```bash
docker compose exec db psql -U app_reservas -d reserva_salas
```

#### 1. Terminal 1

```sql
BEGIN;
CALL criar_reserva(6767676, 'SALA-101', CURRENT_DATE + 22, '16:00', '18:00', 5, 'Terminal 1');
```

#### 2. Terminal 2

```sql
BEGIN;
CALL criar_reserva(6767676, 'SALA-101', CURRENT_DATE + 22, '16:00', '18:00', 5, 'Terminal 1');
```
Após executar esse comando, o seguinte ocorre:

![SIM_1](tests/SIMULTANEOUS_1.png)

Observe que a transação no terminal 2 fica suspensa enquanto a transação do terminal 1 ocorre. Ao concluirmos essa primeira transação:

#### 3. Terminal 1

```sql
COMMIT;
```
![SIM_2](tests/SIMULTANEOUS_2.png)

A segunda transação apresenta erro. Assim, é necessário cancelar ela é necessário um ROLLBACK:

#### 4. Terminal 2

```sql
ROLLBACK;
```
