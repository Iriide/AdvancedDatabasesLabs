-- 1.
Create index IF NOT EXISTS employees_name_index
    on employees (surname);
explain analyze Select * from employees where surname < 'B';
-- Bitmap Heap Scan on employees  (cost=22.86..1962.97 rows=1880 width=49) (actual time=0.105..0.863 rows=964 loops=1)
--   Recheck Cond: (surname < 'B'::text)
--   Heap Blocks: exact=630
--   ->  Bitmap Index Scan on employees_name_index  (cost=0.00..22.39 rows=1880 width=0) (actual time=0.058..0.058 rows=964 loops=1)
--         Index Cond: (surname < 'B'::text)
-- Planning Time: 0.175 ms
-- Execution Time: 0.910 ms

-- The index is being used here

explain analyze Select * from employees where surname >= 'B';
-- Seq Scan on employees  (cost=0.00..3100.00 rows=98120 width=49) (actual time=0.493..10.134 rows=99036 loops=1)
--   Filter: (surname >= 'B'::text)
--   Rows Removed by Filter: 964
-- Planning Time: 0.113 ms
-- Execution Time: 12.839 ms

SET enable_seqscan TO off;

explain analyze Select * from employees where surname < 'B';
-- Bitmap Heap Scan on employees  (cost=22.86..1962.97 rows=1880 width=49) (actual time=0.102..0.869 rows=964 loops=1)
--   Recheck Cond: (surname < 'B'::text)
--   Heap Blocks: exact=630
--   ->  Bitmap Index Scan on employees_name_index  (cost=0.00..22.39 rows=1880 width=0) (actual time=0.055..0.055 rows=964 loops=1)
--         Index Cond: (surname < 'B'::text)
-- Planning Time: 0.080 ms
-- Execution Time: 0.911 ms

explain analyze Select * from employees where surname >= 'B';
-- Bitmap Heap Scan on employees  (cost=1140.72..4217.22 rows=98120 width=49) (actual time=2.365..10.006 rows=99036 loops=1)
--   Recheck Cond: (surname >= 'B'::text)
--   Heap Blocks: exact=1025
--   ->  Bitmap Index Scan on employees_name_index  (cost=0.00..1116.19 rows=98120 width=0) (actual time=2.286..2.286 rows=99036 loops=1)
--         Index Cond: (surname >= 'B'::text)
-- Planning Time: 0.090 ms
-- Execution Time: 12.597 ms

explain analyze Select * from employees where name='Piotr';
-- Seq Scan on employees  (cost=10000000000.00..10000003100.00 rows=645 width=49) (actual time=43.325..47.381 rows=682 loops=1)
--   Filter: (name = 'Piotr'::text)
--   Rows Removed by Filter: 99318
-- Planning Time: 0.088 ms
-- Execution Time: 70.047 ms

-- The cost is being significantly larger than in the other queries because the index on surname is not useful for searching by name.

-- 2.
Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%';
-- Seq Scan on employees  (cost=10000000000.00..10000002076.00 rows=123 width=33) (actual time=16.402..21.677 rows=964 loops=1)
--   Filter: (surname ~~ 'A%'::text)
--   Rows Removed by Filter: 99036
-- Planning Time: 0.072 ms
-- Execution Time: 22.087 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%' or surname like 'a%';
-- Seq Scan on employees  (cost=10000000000.00..10000003350.00 rows=986 width=49) (actual time=18.162..25.343 rows=964 loops=1)
--   Filter: ((surname ~~ 'A%'::text) OR (surname ~~ 'a%'::text))
--   Rows Removed by Filter: 99036
-- Planning Time: 0.074 ms
-- Execution Time: 25.938 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE '%ski';
-- Seq Scan on employees  (cost=10000000000.00..10000002076.00 rows=10 width=33) (actual time=21.966..21.967 rows=0 loops=1)
--   Filter: (surname ~~ '%ski'::text)
--   Rows Removed by Filter: 100000
-- Planning Time: 0.075 ms
-- Execution Time: 22.336 ms

-- The indexes are not used here, as the standard B-tree index is not effective for LIKE patterns
drop index employees_name_index;
create index if not exists employees_like_index
    on employees (surname text_pattern_ops);

Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%';
-- Bitmap Heap Scan on employees  (cost=18.91..902.27 rows=123 width=33) (actual time=0.121..0.971 rows=964 loops=1)
--   Filter: (surname ~~ 'A%'::text)
--   Heap Blocks: exact=550
--   ->  Bitmap Index Scan on employees_like_index  (cost=0.00..18.88 rows=1059 width=0) (actual time=0.076..0.076 rows=964 loops=1)
--         Index Cond: ((surname ~>=~ 'A'::text) AND (surname ~<~ 'B'::text))
-- Planning Time: 0.174 ms
-- Execution Time: 1.019 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%' or surname like 'a%';
-- Bitmap Heap Scan on employees  (cost=40.13..1988.57 rows=986 width=49) (actual time=0.113..1.091 rows=964 loops=1)
--   Recheck Cond: ((surname ~~ 'A%'::text) OR (surname ~~ 'a%'::text))
--   Filter: ((surname ~~ 'A%'::text) OR (surname ~~ 'a%'::text))
--   Heap Blocks: exact=630
--   ->  BitmapOr  (cost=40.13..40.13 rows=1904 width=0) (actual time=0.065..0.066 rows=0 loops=1)
--         ->  Bitmap Index Scan on employees_like_index  (cost=0.00..35.33 rows=1904 width=0) (actual time=0.061..0.061 rows=964 loops=1)
--               Index Cond: ((surname ~>=~ 'A'::text) AND (surname ~<~ 'B'::text))
--         ->  Bitmap Index Scan on employees_like_index  (cost=0.00..4.30 rows=1 width=0) (actual time=0.004..0.004 rows=0 loops=1)
--               Index Cond: ((surname ~>=~ 'a'::text) AND (surname ~<~ 'b'::text))
-- Planning Time: 0.387 ms
-- Execution Time: 1.150 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE '%ski';
-- Seq Scan on employees  (cost=0.00..2076.00 rows=10 width=33) (actual time=6.561..6.564 rows=0 loops=1)
--   Filter: (surname ~~ '%ski'::text)
--   Rows Removed by Filter: 100000
-- Planning Time: 0.094 ms
-- Execution Time: 6.580 ms

-- The index is effective for 'A%' and 'a%' pattern but not for '%ski' pattern.
-- 3.
Drop index employees_like_index;
create index IF NOT EXISTS  employees_index on employees(surname, name);

explain analyze select * from employees where surname='Pindor' and name='Melania';
-- Index Scan using employees_index on employees  (cost=0.42..8.44 rows=1 width=33) (actual time=0.044..0.050 rows=3 loops=1)
--   Index Cond: ((surname = 'Pindor'::text) AND (name = 'Melania'::text))
-- Planning Time: 0.079 ms
-- Execution Time: 0.065 ms
Explain analyze select * from employees where name='Melania' and surname='Pindor';
-- Index Scan using employees_index on employees  (cost=0.42..8.44 rows=1 width=33) (actual time=0.029..0.033 rows=3 loops=1)
--   Index Cond: ((surname = 'Pindor'::text) AND (name = 'Melania'::text))
-- Planning Time: 0.204 ms
-- Execution Time: 0.048 ms

explain analyze select * from employees where surname='Pindor';
-- Bitmap Heap Scan on employees  (cost=4.63..98.32 rows=27 width=33) (actual time=0.033..0.078 rows=27 loops=1)
--   Recheck Cond: (surname = 'Pindor'::text)
--   Heap Blocks: exact=25
--   ->  Bitmap Index Scan on employees_index  (cost=0.00..4.62 rows=27 width=0) (actual time=0.026..0.027 rows=27 loops=1)
--         Index Cond: (surname = 'Pindor'::text)
-- Planning Time: 0.076 ms
-- Execution Time: 0.097 ms

Explain analyze select * from employees where name='Melania';
-- Bitmap Heap Scan on employees  (cost=2366.58..3189.27 rows=650 width=33) (actual time=4.832..5.401 rows=638 loops=1)
--   Recheck Cond: (name = 'Melania'::text)
--   Heap Blocks: exact=454
--   ->  Bitmap Index Scan on employees_index  (cost=0.00..2366.42 rows=650 width=0) (actual time=4.799..4.799 rows=638 loops=1)
--         Index Cond: (name = 'Melania'::text)
-- Planning Time: 0.079 ms
-- Execution Time: 5.437 ms

-- The index is very effective when both surname and name are used in the query and less effective when only one is used. Also, using first indexed column is more effective than using the second one.

-- 4.
explain analyze Select * from employees order by surname;
-- Index Scan using employees_index on employees  (cost=0.42..6420.31 rows=100000 width=33) (actual time=0.030..31.595 rows=100000 loops=1)
-- Planning Time: 0.079 ms
-- Execution Time: 34.304 ms
explain analyze Select * from employees order by salary desc;
-- Sort  (cost=12867.82..13117.82 rows=100000 width=33) (actual time=24.677..31.495 rows=100000 loops=1)
--   Sort Key: salary DESC
--   Sort Method: external merge  Disk: 4824kB
--   ->  Seq Scan on employees  (cost=0.00..1826.00 rows=100000 width=33) (actual time=0.009..4.732 rows=100000 loops=1)
-- Planning Time: 0.053 ms
-- Execution Time: 34.815 ms
explain analyze Select * from employees order by surname desc;
-- Index Scan Backward using employees_index on employees  (cost=0.42..6420.31 rows=100000 width=33) (actual time=0.020..31.059 rows=100000 loops=1)
-- Planning Time: 0.078 ms
-- Execution Time: 33.801 ms
explain analyze Select * from employees order by salary;
-- Sort  (cost=12867.82..13117.82 rows=100000 width=33) (actual time=27.625..34.518 rows=100000 loops=1)
--   Sort Key: salary
--   Sort Method: external merge  Disk: 4824kB
--   ->  Seq Scan on employees  (cost=0.00..1826.00 rows=100000 width=33) (actual time=0.009..4.764 rows=100000 loops=1)
-- Planning Time: 0.063 ms
-- Execution Time: 37.790 ms

-- The index is used for ordering by surname, both ascending and descending. However, the scanning changes to the backward index scan for descending order.
SET enable_seqscan TO off;
explain analyze Select * from employees order by surname;
-- Index Scan using employees_index on employees  (cost=0.42..10516.26 rows=100000 width=49) (actual time=0.018..29.702 rows=100000 loops=1)
-- Planning Time: 0.063 ms
-- Execution Time: 32.418 ms
explain analyze Select * from employees order by salary desc;
-- Sort  (cost=12867.82..13117.82 rows=100000 width=33) (actual time=24.571..31.451 rows=100000 loops=1)
--   Sort Key: salary DESC
--   Sort Method: external merge  Disk: 4824kB
--   ->  Seq Scan on employees  (cost=0.00..1826.00 rows=100000 width=33) (actual time=0.010..4.760 rows=100000 loops=1)
-- Planning Time: 0.059 ms
-- Execution Time: 34.723 ms

explain analyze Select * from employees order by surname desc;
-- Sort  (cost=12867.82..13117.82 rows=100000 width=33) (actual time=73.088..81.104 rows=100000 loops=1)
--   Sort Key: surname DESC
--   Sort Method: external merge  Disk: 4824kB
--   ->  Seq Scan on employees  (cost=0.00..1826.00 rows=100000 width=33) (actual time=0.010..4.757 rows=100000 loops=1)
-- Planning Time: 0.060 ms
-- Execution Time: 84.400 ms
explain analyze Select * from employees order by salary;
-- Sort  (cost=12867.82..13117.82 rows=100000 width=33) (actual time=23.077..29.897 rows=100000 loops=1)
--   Sort Key: salary
--   Sort Method: external merge  Disk: 4824kB
--   ->  Seq Scan on employees  (cost=0.00..1826.00 rows=100000 width=33) (actual time=0.010..4.778 rows=100000 loops=1)
-- Planning Time: 0.078 ms
-- Execution Time: 33.200 ms

-- 5.
drop index employees_index;
CREATE INDEX IF NOT EXISTS employees_surname_low_salary_idx
    ON employees (surname)
    WHERE salary < 10000;

EXPLAIN ANALYZE SELECT * FROM employees WHERE salary < 10000;
-- Bitmap Heap Scan on employees  (cost=485.16..1932.27 rows=49689 width=33) (actual time=1.349..5.931 rows=50136 loops=1)
--   Recheck Cond: (salary < 10000)
--   Heap Blocks: exact=826
--   ->  Bitmap Index Scan on employees_surname_low_salary_idx  (cost=0.00..472.74 rows=49689 width=0) (actual time=1.287..1.287 rows=50136 loops=1)
-- Planning Time: 0.086 ms
-- Execution Time: 7.269 ms

EXPLAIN ANALYZE SELECT * FROM employees WHERE salary >= 10000;
-- Seq Scan on employees  (cost=0.00..2076.00 rows=50311 width=33) (actual time=0.009..6.554 rows=49864 loops=1)
--   Filter: (salary >= 10000)
--   Rows Removed by Filter: 50136
-- Planning Time: 0.113 ms
-- Execution Time: 7.911 ms

explain analyze Select * from employees WHERE salary < 5000;
-- Bitmap Heap Scan on employees  (cost=472.74..1919.85 rows=10 width=33) (actual time=5.466..5.466 rows=0 loops=1)
--   Recheck Cond: (salary < 10000)
--   Filter: (salary < 5000)
--   Rows Removed by Filter: 50136
--   Heap Blocks: exact=826
--   ->  Bitmap Index Scan on employees_surname_low_salary_idx  (cost=0.00..472.74 rows=49689 width=0) (actual time=1.252..1.252 rows=50136 loops=1)
-- Planning Time: 0.168 ms
-- Execution Time: 5.486 ms

explain analyze Select * from employees WHERE salary BETWEEN 8000 AND 12000;
-- Seq Scan on employees  (cost=0.00..2326.00 rows=40014 width=33) (actual time=0.007..6.607 rows=40009 loops=1)
--   Filter: ((salary >= 8000) AND (salary <= 12000))
--   Rows Removed by Filter: 59991
-- Planning Time: 0.113 ms
-- Execution Time: 7.728 ms

-- 6.
drop index employees_surname_low_salary_idx;
create index IF NOT EXISTS employees_pattern_index
    on employees (lower(surname));
Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%';
-- Seq Scan on employees  (cost=0.00..3100.00 rows=976 width=49) (actual time=0.513..7.103 rows=964 loops=1)
--   Filter: (surname ~~ 'A%'::text)
--   Rows Removed by Filter: 99036
-- Planning Time: 0.396 ms
-- Execution Time: 7.160 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE 'A%' or surname like 'a%';
-- Seq Scan on employees  (cost=10000000000.00..10000003350.00 rows=986 width=49) (actual time=19.049..24.669 rows=964 loops=1)
--   Filter: ((surname ~~ 'A%'::text) OR (surname ~~ 'a%'::text))
--   Rows Removed by Filter: 99036
-- Planning Time: 0.073 ms
-- JIT:
--   Functions: 2
-- "  Options: Inlining true, Optimization true, Expressions true, Deforming true"
-- "  Timing: Generation 0.343 ms, Inlining 2.581 ms, Optimization 10.595 ms, Emission 5.251 ms, Total 18.769 ms"
-- Execution Time: 25.080 ms
Explain analyze SELECT * FROM employees WHERE surname LIKE '%ski';
-- Seq Scan on employees  (cost=10000000000.00..10000003100.00 rows=10 width=49) (actual time=22.963..22.964 rows=0 loops=1)
--   Filter: (surname ~~ '%ski'::text)
--   Rows Removed by Filter: 100000
-- Planning Time: 0.072 ms
-- JIT:
--   Functions: 2
-- "  Options: Inlining true, Optimization true, Expressions true, Deforming true"
-- "  Timing: Generation 0.304 ms, Inlining 2.470 ms, Optimization 9.728 ms, Emission 4.485 ms, Total 16.986 ms"
-- Execution Time: 23.312 ms

-- 7.
drop index employees_pattern_index;

alter table employees
    add column location point;

update employees
set location = point(random()*100, random()*100)
WHERE location IS NULL;

explain analyze SELECT *
                FROM employees
                WHERE (location)[0] > 0
                  AND (location)[1] > 0;
-- Seq Scan on employees  (cost=0.00..3350.00 rows=11111 width=49) (actual time=0.641..10.894 rows=100000 loops=1)
--   Filter: ((location[0] > '0'::double precision) AND (location[1] > '0'::double precision))
-- Planning Time: 0.076 ms
-- Execution Time: 13.643 ms

create index IF NOT EXISTS employees_location_index
    on employees using gist (location);

EXPLAIN ANALYZE
SELECT *
FROM employees
WHERE location <@ circle(point(0, 0), 20);
-- Bitmap Heap Scan on employees  (cost=5.06..330.64 rows=100 width=49) (actual time=0.481..2.021 rows=3148 loops=1)
-- "  Recheck Cond: (location <@ '<(0,0),20>'::circle)"
--   Heap Blocks: exact=970
--   ->  Bitmap Index Scan on employees_location_index  (cost=0.00..5.03 rows=100 width=0) (actual time=0.399..0.399 rows=3148 loops=1)
-- "        Index Cond: (location <@ '<(0,0),20>'::circle)"
-- Planning Time: 0.083 ms
-- Execution Time: 2.125 ms

EXPLAIN ANALYZE SELECT * FROM employees WHERE circle(point(0, 0), 20) @> location;
-- Bitmap Heap Scan on employees  (cost=5.06..330.64 rows=100 width=49) (actual time=0.537..2.126 rows=3148 loops=1)
-- "  Recheck Cond: ('<(0,0),20>'::circle @> location)"
--   Heap Blocks: exact=970
--   ->  Bitmap Index Scan on employees_location_index  (cost=0.00..5.03 rows=100 width=0) (actual time=0.463..0.463 rows=3148 loops=1)
-- "        Index Cond: (location <@ '<(0,0),20>'::circle)"
-- Planning Time: 0.114 ms
-- Execution Time: 2.234 ms
explain analyze SELECT * FROM employees WHERE location <-> point '(0,0)' <= 20;
-- Seq Scan on employees  (cost=0.00..3350.00 rows=33333 width=49) (actual time=0.680..8.031 rows=3148 loops=1)
-- "  Filter: ((location <-> '(0,0)'::point) <= '20'::double precision)"
--   Rows Removed by Filter: 96852
-- Planning Time: 0.076 ms
-- Execution Time: 8.126 ms
drop index employees_location_index;