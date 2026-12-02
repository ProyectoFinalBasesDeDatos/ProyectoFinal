-- Etapa 4: análisis (11 consultas)
/*
+==============================================================================+
|  14_analisis.sql  -  Etapa 4: analisis de resultados                         |
+==============================================================================+
|  Todas las consultas usan el esquema normalizado (Etapa 3).                  |
|  Objetivo: describir cuando, donde y que delitos se denuncian en la CDMX     |
|  (2016-2019) y cuanto tarda en abrirse la carpeta despues del hecho.         |
+==============================================================================+
*/

-- ============================================================================
-- Parte 0: columnas nuevas (vista, no guarda datos nuevos)
-- ============================================================================
drop view if exists normalizado.carpetas_analisis;

create view normalizado.carpetas_analisis as
select c.*,
       (c.fechainicio - c.fechahecho) as rezago_dias,
       (array['lunes','martes','miercoles','jueves','viernes','sabado','domingo'])
           [extract(isodow from c.fechahecho)::int] as dia_semana,
       case when extract(hour from c.horahecho) < 6  then 'madrugada'
            when extract(hour from c.horahecho) < 12 then 'manana'
            when extract(hour from c.horahecho) < 18 then 'tarde'
            else 'noche' end as turno,
       date_trunc('month', c.fechahecho)::date as periodo_hecho
from normalizado.carpetas_completas c;

-- Consulta 0: la vista calcula las columnas nuevas para todas las filas
select count(*)                                                as filas,
       count(*) filter (where dia_semana is null or turno is null) as nulos,
       min(rezago_dias)                                        as rezago_min,
       max(rezago_dias)                                        as rezago_max
from normalizado.carpetas_analisis;

-- Consulta 0b: carpetas con mayor rezago y cuantas tienen rezagos grandes
select id_carpeta, fechahecho, fechainicio, rezago_dias, delito, alcaldiahechos
from normalizado.carpetas_analisis
order by rezago_dias desc
limit 15;

select count(*) filter (where rezago_dias > 365)                  as mas_1_anio,
       count(*) filter (where rezago_dias > 3650)                 as mas_10_anios,
       count(*) filter (where extract(year from fechahecho) < 2016) as antes_2016
from normalizado.carpetas_analisis;

-- ============================================================================
-- Parte 1: carpetas por categoria de delito y anio
-- ============================================================================

-- Consulta 1: carpetas por categoria y ano del hecho, con total y porcentaje
select categoria_delito,
       count(*) filter (where fechahecho < date '2016-01-01') as antes_2016,
       count(*) filter (where extract(year from fechahecho) = 2016) as a2016,
       count(*) filter (where extract(year from fechahecho) = 2017) as a2017,
       count(*) filter (where extract(year from fechahecho) = 2018) as a2018,
       count(*) filter (where extract(year from fechahecho) = 2019) as a2019,
       count(*)                                  as total,
       round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_total
from normalizado.carpetas_analisis
group by categoria_delito
order by total desc;

-- ============================================================================
-- Parte 2: los delitos mas comunes
-- ============================================================================

-- Consulta 2: los 10 delitos con mas carpetas, con su lugar, porcentaje y porcentaje acumulado
select rank() over (order by count(*) desc)                    as lugar,
       delito,
       categoria_delito,
       count(*)                                                as carpetas,
       round(100.0 * count(*) / sum(count(*)) over (), 2)      as pct_total,
       round(100.0 * sum(count(*)) over (order by count(*) desc, delito)
                   / sum(count(*)) over (), 2)                 as pct_acumulado
from normalizado.carpetas_completas
group by delito, categoria_delito
order by carpetas desc
limit 10;

-- ============================================================================
-- Parte 3: meses y evolucion mensual
-- ============================================================================

-- Consulta 3a: carpetas por mes del hecho (2016-2019), cambio contra el mes anterior y promedio movil de 3 meses
with mensual as (
  select periodo_hecho, count(*) as carpetas
  from normalizado.carpetas_analisis
  where fechahecho >= date '2016-01-01'
  group by periodo_hecho
)
select to_char(periodo_hecho, 'YYYY-MM') as mes,
       carpetas,
       carpetas - lag(carpetas) over (order by periodo_hecho) as cambio,
       round(100.0 * (carpetas - lag(carpetas) over (order by periodo_hecho))
             / lag(carpetas) over (order by periodo_hecho), 1) as cambio_pct,
       round(avg(carpetas) over (order by periodo_hecho
                                 rows between 2 preceding and current row), 0) as prom_movil_3m
from mensual
order by periodo_hecho;

-- Consulta 3b: meses del anio (del hecho) ordenados por su indice (2016-2018), relativo al promedio mensual de su anio
with mensual as (
  select extract(year from fechahecho)::int as anio, extract(month from fechahecho)::int as mes_num, count(*) as carpetas
  from normalizado.carpetas_analisis
  where fechahecho between date '2016-01-01' and date '2018-12-31'
  group by 1, 2
), indice as (
  select anio, mes_num, carpetas,
         carpetas / avg(carpetas) over (partition by anio) as idx
  from mensual
)
select rank() over (order by avg(idx) desc) as lugar,
       (array['enero','febrero','marzo','abril','mayo','junio','julio','agosto',
              'septiembre','octubre','noviembre','diciembre'])[mes_num] as mes,
       sum(carpetas) as carpetas
from indice
group by mes_num
order by lugar;

-- ============================================================================
-- Parte 4: turno del dia y dia de la semana
-- ============================================================================

-- Consulta 4a: carpetas por dia de la semana (del hecho) y turno del dia
select dia_semana,
       count(*) filter (where turno = 'madrugada') as madrugada,
       count(*) filter (where turno = 'manana')    as manana,
       count(*) filter (where turno = 'tarde')     as tarde,
       count(*) filter (where turno = 'noche')     as noche,
       count(*)                                    as total,
       round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_total
from normalizado.carpetas_analisis
group by dia_semana, extract(isodow from fechahecho)
order by extract(isodow from fechahecho);

-- Consulta 4b: carpetas por turno del dia
select turno,
       count(*) as carpetas,
       round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_total
from normalizado.carpetas_analisis
group by turno
order by carpetas desc;

-- ============================================================================
-- Parte 5: delito que domina en cada turno del dia
-- ============================================================================

-- Consulta 5: los 3 delitos con mas carpetas en cada turno y su porcentaje dentro del turno
with conteo as (
  select turno, delito, count(*) as carpetas
  from normalizado.carpetas_analisis
  group by turno, delito
), ordenado as (
  select turno, delito, carpetas,
         row_number() over (partition by turno order by carpetas desc, delito) as puesto,
         round(100.0 * carpetas / sum(carpetas) over (partition by turno), 2) as pct_turno
  from conteo
)
select turno, puesto, delito, carpetas, pct_turno
from ordenado
where puesto <= 3
order by case turno when 'madrugada' then 1 when 'manana' then 2 when 'tarde' then 3 else 4 end, puesto;

-- ============================================================================
-- Parte 6: alcaldias por volumen y delito principal
-- ============================================================================

-- Consulta 6: alcaldias por numero de carpetas, con su delito principal
with por_alcaldia as (
  select alcaldiahechos, count(*) as carpetas
  from normalizado.carpetas_analisis
  group by alcaldiahechos
), por_delito as (
  select alcaldiahechos, delito, count(*) as n_delito,
         row_number() over (partition by alcaldiahechos order by count(*) desc, delito) as puesto
  from normalizado.carpetas_analisis
  group by alcaldiahechos, delito
)
select rank() over (order by a.carpetas desc) as lugar,
       a.alcaldiahechos as alcaldia,
       a.carpetas,
       round(100.0 * a.carpetas / sum(a.carpetas) over (), 2) as pct_total,
       d.delito as delito_principal,
       d.n_delito,
       round(100.0 * d.n_delito / a.carpetas, 2) as pct_alcaldia
from por_alcaldia a
join por_delito d on d.alcaldiahechos = a.alcaldiahechos and d.puesto = 1
order by lugar;

-- ============================================================================
-- Parte 7: delitos graves por alcaldia y ano
-- ============================================================================

-- Consulta 7: proporcion de delitos graves por alcaldia y ano del hecho (2016-2018), su cambio contra el ano anterior
-- y los 3 delitos graves mas frecuentes de cada alcaldia
with graves as (
  select *
  from normalizado.carpetas_analisis
  where fechahecho between date '2016-01-01' and date '2018-12-31'
    and alcaldiahechos is not null
), anual as (
  select alcaldiahechos,
         extract(year from fechahecho)::int as anio,
         count(*) as total,
         count(*) filter (where delito in (
           'HOMICIDIO POR ARMA DE FUEGO',
           'HOMICIDIO POR ARMA BLANCA',
           'HOMICIDIO POR GOLPES',
           'HOMICIDIO POR AHORCAMIENTO',
           'HOMICIDIOS INTENCIONALES (OTROS)',
           'FEMINICIDIO',
           'TENTATIVA DE HOMICIDIO',
           'SECUESTRO EXPRESS (PARA COMETER ROBO O EXTORSIÓN)',
           'PLAGIO O SECUESTRO',
           'PRIVACION DE LA LIBERTAD PERSONAL',
           'DESAPARICION FORZADA DE PERSONAS',
           'TRATA DE PERSONAS',
           'VIOLACION',
           'VIOLACION EQUIPARADA',
           'VIOLACION TUMULTUARIA',
           'ABUSO SEXUAL',
           'LESIONES INTENCIONALES POR ARMA DE FUEGO',
           'LESIONES INTENCIONALES POR ARMA BLANCA',
           'TORTURA',
           'EXTORSION',
           'ROBO A NEGOCIO CON VIOLENCIA',
           'ROBO A CASA HABITACION CON VIOLENCIA',
           'ROBO A TRANSEUNTE SALIENDO DEL CAJERO CON VIOLENCIA',
           'ROBO A PASAJERO A BORDO DE TAXI CON VIOLENCIA',
           'ROBO A TRANSEUNTE EN VIA PUBLICA CON VIOLENCIA')) as graves
  from graves
  group by alcaldiahechos, extract(year from fechahecho)
), con_prop as (
  select *, round(100.0 * graves / total, 2) as pct_graves
  from anual
), con_cambio as (
  select *, round(pct_graves - lag(pct_graves) over (partition by alcaldiahechos order by anio), 2) as cambio_pp
  from con_prop
), principal as (
  select alcaldiahechos, delito as grave_principal,
         row_number() over (partition by alcaldiahechos order by count(*) desc, delito) as puesto
  from graves
  where delito in (
           'HOMICIDIO POR ARMA DE FUEGO',
           'HOMICIDIO POR ARMA BLANCA',
           'HOMICIDIO POR GOLPES',
           'HOMICIDIO POR AHORCAMIENTO',
           'HOMICIDIOS INTENCIONALES (OTROS)',
           'FEMINICIDIO',
           'TENTATIVA DE HOMICIDIO',
           'SECUESTRO EXPRESS (PARA COMETER ROBO O EXTORSIÓN)',
           'PLAGIO O SECUESTRO',
           'PRIVACION DE LA LIBERTAD PERSONAL',
           'DESAPARICION FORZADA DE PERSONAS',
           'TRATA DE PERSONAS',
           'VIOLACION',
           'VIOLACION EQUIPARADA',
           'VIOLACION TUMULTUARIA',
           'ABUSO SEXUAL',
           'LESIONES INTENCIONALES POR ARMA DE FUEGO',
           'LESIONES INTENCIONALES POR ARMA BLANCA',
           'TORTURA',
           'EXTORSION',
           'ROBO A NEGOCIO CON VIOLENCIA',
           'ROBO A CASA HABITACION CON VIOLENCIA',
           'ROBO A TRANSEUNTE SALIENDO DEL CAJERO CON VIOLENCIA',
           'ROBO A PASAJERO A BORDO DE TAXI CON VIOLENCIA',
           'ROBO A TRANSEUNTE EN VIA PUBLICA CON VIOLENCIA')
  group by alcaldiahechos, delito
)
select c.alcaldiahechos as alcaldia,
       sum(c.graves) as graves,
       max(c.pct_graves) filter (where c.anio = 2016) as pct_2016,
       max(c.pct_graves) filter (where c.anio = 2017) as pct_2017,
       max(c.pct_graves) filter (where c.anio = 2018) as pct_2018,
       max(c.cambio_pp)  filter (where c.anio = 2017) as cambio_2017,
       max(c.cambio_pp)  filter (where c.anio = 2018) as cambio_2018,
       t.grave_1, t.grave_2, t.grave_3
from con_cambio c
join (select alcaldiahechos,
             max(grave_principal) filter (where puesto = 1) as grave_1,
             max(grave_principal) filter (where puesto = 2) as grave_2,
             max(grave_principal) filter (where puesto = 3) as grave_3
      from principal
      where puesto <= 3
      group by alcaldiahechos) t on t.alcaldiahechos = c.alcaldiahechos
group by c.alcaldiahechos, t.grave_1, t.grave_2, t.grave_3
order by sum(c.graves) desc;

-- ============================================================================
-- Parte 8: rezago entre el hecho y la apertura de la carpeta por delito
-- ============================================================================

-- Consulta 8: rezago entre el hecho y la apertura de la carpeta por delito (delitos con al menos 1,000 carpetas)
select delito,
       count(*) as carpetas,
       percentile_cont(0.5) within group (order by rezago_dias) as mediana_dias,
       round(avg(rezago_dias), 1) as promedio_dias,
       round(100.0 * count(*) filter (where rezago_dias > 30) / count(*), 2) as pct_mas_30_dias,
       round(100.0 * count(*) filter (where rezago_dias > 365) / count(*), 2) as pct_mas_1_anio
from normalizado.carpetas_analisis
group by delito
having count(*) >= 1000
order by mediana_dias desc, carpetas desc
limit 15;

-- ============================================================================
-- Parte 9: carga y rezago por fiscalia
-- ============================================================================

-- Consulta 9: las 15 fiscalias con mayor proporcion de carpetas abiertas despues de 30 dias, con su carga
with por_fiscalia as (
  select fiscalia,
         count(*) as carpetas,
         round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_total,
         percentile_cont(0.5) within group (order by rezago_dias) as mediana_dias,
         round(100.0 * count(*) filter (where rezago_dias > 30) / count(*), 2) as pct_mas_30_dias,
         round(100.0 * count(*) filter (where rezago_dias > 365) / count(*), 2) as pct_mas_1_anio
  from normalizado.carpetas_analisis
  group by fiscalia
)
select rank() over (order by carpetas desc) as lugar_carga,
       fiscalia, carpetas, pct_total, mediana_dias, pct_mas_30_dias, pct_mas_1_anio
from por_fiscalia
order by pct_mas_30_dias desc
limit 15;

-- ============================================================================
-- Parte 10: concentracion de carpetas por colonia
-- ============================================================================

-- Consulta 10a: las 15 colonias con mas carpetas y su porcentaje acumulado (carpetas con colonia registrada)
with por_colonia as (
  select colonia_datos as colonia, alcaldiahechos as alcaldia, count(*) as carpetas
  from normalizado.carpetas_analisis
  where colonia_datos is not null
  group by colonia_datos, alcaldiahechos
)
select rank() over (order by carpetas desc) as lugar,
       colonia, alcaldia, carpetas,
       round(100.0 * carpetas / sum(carpetas) over (), 2) as pct_total,
       round(100.0 * sum(carpetas) over (order by carpetas desc, colonia, alcaldia) / sum(carpetas) over (), 2) as pct_acumulado
from por_colonia
order by carpetas desc, colonia, alcaldia
limit 15;

-- Consulta 10b: cuantas colonias hacen falta para llegar al 25, 50 y 80 por ciento de las carpetas
with por_colonia as (
  select colonia_datos as colonia, alcaldiahechos as alcaldia, count(*) as carpetas
  from normalizado.carpetas_analisis
  where colonia_datos is not null
  group by colonia_datos, alcaldiahechos
), acumulado as (
  select row_number() over (order by carpetas desc, colonia, alcaldia) as n_colonias,
         100.0 * sum(carpetas) over (order by carpetas desc, colonia, alcaldia) / sum(carpetas) over () as pct_acumulado
  from por_colonia
)
select count(*) as colonias_totales,
       min(n_colonias) filter (where pct_acumulado >= 25) as para_25_pct,
       min(n_colonias) filter (where pct_acumulado >= 50) as para_50_pct,
       min(n_colonias) filter (where pct_acumulado >= 80) as para_80_pct
from acumulado;

-- ============================================================================
-- Parte 11: delitos que mas crecieron y que mas bajaron entre 2016 y 2018
-- ============================================================================

-- Consulta 11: delitos que mas crecieron y que mas bajaron entre 2016 y 2018 (ano del hecho), con al menos 500 carpetas en 2016
with anual as (
  select delito,
         extract(year from fechahecho)::int as anio,
         count(*) as carpetas
  from normalizado.carpetas_analisis
  where fechahecho between date '2016-01-01' and date '2018-12-31'
  group by delito, extract(year from fechahecho)
), con_lag as (
  select delito, anio, carpetas,
         lag(carpetas) over (partition by delito order by anio) as anterior
  from anual
), variacion as (
  select delito,
         max(carpetas) filter (where anio = 2016) as c_2016,
         max(carpetas) filter (where anio = 2017) as c_2017,
         max(carpetas) filter (where anio = 2018) as c_2018,
         round(100.0 * (max(carpetas) filter (where anio = 2017) - max(carpetas) filter (where anio = 2016))
               / max(carpetas) filter (where anio = 2016), 1) as var_2017_pct,
         round(100.0 * (max(carpetas) filter (where anio = 2018) - max(anterior) filter (where anio = 2018))
               / max(anterior) filter (where anio = 2018), 1) as var_2018_pct,
         round(100.0 * (max(carpetas) filter (where anio = 2018) - max(carpetas) filter (where anio = 2016))
               / max(carpetas) filter (where anio = 2016), 1) as var_2016_2018_pct
  from con_lag
  group by delito
  having max(carpetas) filter (where anio = 2016) >= 500
     and max(carpetas) filter (where anio = 2018) is not null
), ordenado as (
  select *,
         rank() over (order by var_2016_2018_pct desc) as sube,
         rank() over (order by var_2016_2018_pct asc) as baja
  from variacion
)
select case when sube <= 10 then 'sube' else 'baja' end as tendencia,
       delito, c_2016, c_2017, c_2018, var_2017_pct, var_2018_pct, var_2016_2018_pct
from ordenado
where sube <= 10 or baja <= 10
order by var_2016_2018_pct desc;
