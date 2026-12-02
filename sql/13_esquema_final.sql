-- Etapa 3: esquema final normalizado
-- =====================================================================
-- ESQUEMA FINAL (Etapa 3, Paso 7)
-- Crea las cuatro tablas normalizadas del Paso 5 (en 4NF segun el Paso 6)
-- con sus llaves primarias y foraneas, y las llena desde limpio.carpetas.
-- limpio.carpetas no se modifica. Se puede volver a correr: borra y rehace
-- el esquema normalizado.
-- =====================================================================

drop schema if exists normalizado cascade;
create schema normalizado;

-- ---------------------------------------------------------------------
-- 1. Creacion de las tablas (primero las que se referencian)
-- ---------------------------------------------------------------------

-- delito -> categoria_delito
create table normalizado.delitos (
  delito           text primary key,
  categoria_delito text not null
);

-- FechaInicio -> ao_inicio, mes_inicio
create table normalizado.fechas_inicio (
  fechainicio date    primary key,
  ao_inicio   integer not null,
  mes_inicio  text    not null
);

-- FechaHecho -> ao_hechos, mes_hechos
create table normalizado.fechas_hecho (
  fechahecho date    primary key,
  ao_hechos  integer not null,
  mes_hechos text    not null
);

-- Lo propio de cada carpeta; id_carpeta determina todo lo demas
create table normalizado.carpetas_base (
  id_carpeta           bigint primary key,
  fechahecho           date   not null references normalizado.fechas_hecho (fechahecho),
  horahecho            time   not null,
  fechainicio          date   not null references normalizado.fechas_inicio (fechainicio),
  horainicio           time   not null,
  delito               text   not null references normalizado.delitos (delito),
  fiscalia             text,
  agencia              text,
  unidad_investigacion text,
  alcaldiahechos       text,
  municipio_hechos     text,
  colonia_datos        text,
  fgj_colonia_registro text,
  longitud             numeric,
  latitud              numeric
);

-- ---------------------------------------------------------------------
-- 2. Carga: proyecciones (select distinct) de limpio.carpetas
-- ---------------------------------------------------------------------
insert into normalizado.delitos
select distinct delito, categoria_delito from limpio.carpetas;

insert into normalizado.fechas_inicio
select distinct fechainicio, ao_inicio, mes_inicio from limpio.carpetas;

insert into normalizado.fechas_hecho
select distinct fechahecho, ao_hechos, mes_hechos from limpio.carpetas;

insert into normalizado.carpetas_base
select id_carpeta, fechahecho, horahecho, fechainicio, horainicio, delito,
       fiscalia, agencia, unidad_investigacion, alcaldiahechos,
       municipio_hechos, colonia_datos, fgj_colonia_registro, longitud, latitud
from limpio.carpetas;

-- ---------------------------------------------------------------------
-- 3. Vista que reconstruye la tabla ancha (mismas columnas y orden que
--    limpio.carpetas) para las consultas de la Etapa 4
-- ---------------------------------------------------------------------
create view normalizado.carpetas_completas as
select c.id_carpeta, h.ao_hechos, h.mes_hechos, c.fechahecho, c.horahecho,
       i.ao_inicio, i.mes_inicio, c.fechainicio, c.horainicio,
       c.delito, c.fiscalia, c.agencia, c.unidad_investigacion,
       d.categoria_delito, c.alcaldiahechos, c.municipio_hechos,
       c.colonia_datos, c.fgj_colonia_registro, c.longitud, c.latitud
from normalizado.carpetas_base c
join normalizado.delitos       d using (delito)
join normalizado.fechas_inicio i using (fechainicio)
join normalizado.fechas_hecho  h using (fechahecho);

-- ---------------------------------------------------------------------
-- COMPROBACIONES
-- ---------------------------------------------------------------------

-- CONSULTA 1. Filas de cada tabla (se esperan 274, 1277, 4759 y 808582).
select 'delitos' as tabla, count(*) as filas from normalizado.delitos
union all
select 'fechas_inicio', count(*) from normalizado.fechas_inicio
union all
select 'fechas_hecho', count(*) from normalizado.fechas_hecho
union all
select 'carpetas_base', count(*) from normalizado.carpetas_base;

-- CONSULTA 2. La vista debe ser igual a limpio.carpetas: 808582 filas,
-- 0 que sobran y 0 que faltan.
select (select count(*) from normalizado.carpetas_completas) as filas_vista,
       (select count(*) from (select * from normalizado.carpetas_completas
                              except
                              select * from limpio.carpetas) t) as sobran,
       (select count(*) from (select * from limpio.carpetas
                              except
                              select * from normalizado.carpetas_completas) t) as faltan;