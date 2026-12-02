-- Etapa 3: descomposición sin pérdida
/*
 11_descomposicion.sql — Descomposicion sin perdida de limpio.carpetas (Etapa 3, Paso 5)

 Se aplica el Algoritmo 11.2.7 (descomposicion BCNF) de Abiteboul, Hull y Vianu
 (1995) con las tres DF aceptadas en el Paso 1. Cada corte usa la Proposicion
 8.2.2 (teorema de Heath): si X -> Y se cumple, la tabla es la union natural de
 sus proyecciones sobre XY y sobre X mas el resto. Resultado: cuatro tablas.
   delitos         (delito, categoria_delito)
   fechas_inicio   (fechainicio, ao_inicio, mes_inicio)
   fechas_hecho    (fechahecho, ao_hechos, mes_hechos)
   carpetas_base   (id_carpeta y los otros 14 atributos)
 Todavia no se crean tablas: las proyecciones se calculan con with, y se comprueba
 en los datos que la union natural las reconstruye sin perder ni inventar filas.
*/

-- 1. Tamano de cada proyeccion.
select
	(select count(*) from (select distinct delito, categoria_delito
		from limpio.carpetas) t) as delitos,
	(select count(*) from (select distinct fechainicio, ao_inicio, mes_inicio
		from limpio.carpetas) t) as fechas_inicio,
	(select count(*) from (select distinct fechahecho, ao_hechos, mes_hechos
		from limpio.carpetas) t) as fechas_hecho,
	(select count(*) from limpio.carpetas) as carpetas_base;

-- 2. Cada proyeccion cumple BCNF: su lado izquierdo es llave (filas = valores distintos).
select
	(select count(distinct delito) from limpio.carpetas) as delitos_llave,
	(select count(*) from (select distinct delito, categoria_delito
		from limpio.carpetas) t) as delitos_filas,
	(select count(distinct fechainicio) from limpio.carpetas) as inicio_llave,
	(select count(*) from (select distinct fechainicio, ao_inicio, mes_inicio
		from limpio.carpetas) t) as inicio_filas,
	(select count(distinct fechahecho) from limpio.carpetas) as hecho_llave,
	(select count(*) from (select distinct fechahecho, ao_hechos, mes_hechos
		from limpio.carpetas) t) as hecho_filas;

-- 3. Sin perdida: la union natural de las cuatro proyecciones tiene las mismas
--    filas que la tabla original.
with delitos as (
	select distinct delito, categoria_delito from limpio.carpetas
), fechas_inicio as (
	select distinct fechainicio, ao_inicio, mes_inicio from limpio.carpetas
), fechas_hecho as (
	select distinct fechahecho, ao_hechos, mes_hechos from limpio.carpetas
), carpetas_base as (
	select id_carpeta, fechahecho, horahecho, fechainicio, horainicio, delito,
		fiscalia, agencia, unidad_investigacion, alcaldiahechos, municipio_hechos,
		colonia_datos, fgj_colonia_registro, longitud, latitud
	from limpio.carpetas
), reconstruida as (
	select b.id_carpeta, h.ao_hechos, h.mes_hechos, b.fechahecho, b.horahecho,
		i.ao_inicio, i.mes_inicio, b.fechainicio, b.horainicio, b.delito,
		b.fiscalia, b.agencia, b.unidad_investigacion, d.categoria_delito,
		b.alcaldiahechos, b.municipio_hechos, b.colonia_datos,
		b.fgj_colonia_registro, b.longitud, b.latitud
	from carpetas_base b
	join delitos d using (delito)
	join fechas_inicio i using (fechainicio)
	join fechas_hecho h using (fechahecho)
), original as (
	select id_carpeta, ao_hechos, mes_hechos, fechahecho, horahecho,
		ao_inicio, mes_inicio, fechainicio, horainicio, delito,
		fiscalia, agencia, unidad_investigacion, categoria_delito,
		alcaldiahechos, municipio_hechos, colonia_datos,
		fgj_colonia_registro, longitud, latitud
	from limpio.carpetas
)
select
	(select count(*) from reconstruida) as filas_reconstruidas,
	(select count(*) from (select * from reconstruida except select * from original) t) as sobran,
	(select count(*) from (select * from original except select * from reconstruida) t) as faltan;