-- Etapa 3: multivaluadas, 4NF y 5NF
-- =====================================================================
-- DEPENDENCIAS MULTIVALUADAS Y 4NF
-- Teorema de Fagin (lamina, Teorema 9.6): X ->> Y se cumple si y solo si
--   la tabla = (proyeccion sobre XY) JOIN (proyeccion sobre XW), W = U - XY.
-- La union siempre contiene a la tabla. Si tiene MAS filas, X ->> Y NO se cumple.
-- Se prueba cada candidata contando las filas de la union.
-- Si la union tiene las mismas filas que la tabla, la candidata se cumple.
-- Todas se esperan MAYORES: ninguna multivaluada no trivial se cumple.
-- =====================================================================

-- CONSULTA 1. carpetas_base (15 atributos, llave id_carpeta).
-- Candidatas: dado X, los delitos son independientes del resto de la fila.
-- La proyeccion sobre XW tiene una fila por carpeta (id_carpeta esta en W),
-- asi que se une con la propia tabla.
select 'fiscalia ->> delito' as candidata,
       (select count(*) from limpio.carpetas) as filas_tabla,
       (select count(*)
          from (select distinct fiscalia, delito from limpio.carpetas) xy
          join limpio.carpetas xw using (fiscalia)) as filas_union
union all
select 'agencia ->> delito',
       (select count(*) from limpio.carpetas),
       (select count(*)
          from (select distinct agencia, delito from limpio.carpetas) xy
          join limpio.carpetas xw using (agencia))
union all
select 'fechahecho ->> delito',
       (select count(*) from limpio.carpetas),
       (select count(*)
          from (select distinct fechahecho, delito from limpio.carpetas) xy
          join limpio.carpetas xw using (fechahecho));

-- CONSULTA 2. fechas_inicio(fechainicio, ao_inicio, mes_inicio).
-- Candidata: ao_inicio ->> mes_inicio.
with fi as (
  select distinct fechainicio, ao_inicio, mes_inicio from limpio.carpetas
)
select (select count(*) from fi) as filas_tabla,
       (select count(*)
          from (select distinct ao_inicio, mes_inicio from fi) xy
          join (select ao_inicio, fechainicio from fi) xw using (ao_inicio)) as filas_union;

-- CONSULTA 3. fechas_hecho(fechahecho, ao_hechos, mes_hechos).
-- Candidata: ao_hechos ->> mes_hechos.
with fh as (
  select distinct fechahecho, ao_hechos, mes_hechos from limpio.carpetas
)
select (select count(*) from fh) as filas_tabla,
       (select count(*)
          from (select distinct ao_hechos, mes_hechos from fh) xy
          join (select ao_hechos, fechahecho from fh) xw using (ao_hechos)) as filas_union;