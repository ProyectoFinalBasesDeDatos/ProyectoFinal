-- Etapa 3: clausura y claves candidatas
/*
 09_claves.sql

 Segun el Lema 8.2.6 y la seccion 11.2 (Abiteboul, Hull y Vianu, 1995), un grupo
 de atributos X es superllave cuando su clausura X* es todo U. En el documento
 de normalizacion (Paso 3) se calcula asi, a mano:
   Paso 1. Se escoge un grupo de atributos de partida.
   Paso 2. Se revisan las DF una por una: si ya se tiene el atributo de la
           izquierda, se suman los de la derecha.
   Paso 3. Se cuentan los atributos que se conocen: si son los 20, el grupo
           identifica la fila y es superllave.
 Estas consultas hacen lo mismo en los datos. Para cada grupo:
   Paso 1: se escoge el grupo (el select distinct).
   Paso 2: las DF de 07_dependencias.sql dicen que los atributos derivados no
           agregan combinaciones nuevas, asi que basta contar el grupo.
   Paso 3: se compara el numero de combinaciones distintas del grupo con el
           numero de filas. Si son iguales, el grupo identifica cada fila.
 Los datos solo muestran lo que pasa en esta instancia; la llave la fija la teoria.
*/

-- Grupo A: los 15 atributos que ninguna DF produce.
-- Se espera filas = combinaciones_distintas (808582): es superllave.
select count(*) as filas,
	(select count(*) from (
		select distinct id_carpeta, fechahecho, horahecho, fechainicio, horainicio,
			delito, fiscalia, agencia, unidad_investigacion, alcaldiahechos,
			municipio_hechos, colonia_datos, fgj_colonia_registro, longitud, latitud
		from limpio.carpetas) t) as combinaciones_distintas
from limpio.carpetas;

-- Grupo B: {delito, FechaInicio, FechaHecho}.
-- Se espera combinaciones_distintas menor que filas: no es superllave.
select count(*) as filas,
	(select count(*) from (
		select distinct delito, fechainicio, fechahecho
		from limpio.carpetas) t) as combinaciones_distintas
from limpio.carpetas;

-- Grupo C: {id_carpeta}, la llave sustituta.
-- Se espera filas = combinaciones_distintas (808582): es la llave candidata.
select count(*) as filas,
	(select count(*) from (
		select distinct id_carpeta
		from limpio.carpetas) t) as combinaciones_distintas
from limpio.carpetas;

-- Grupo D: los 19 atributos del dataset (sin id_carpeta).
-- No se repiten en esta instancia (combinaciones_distintas = filas), pero eso
-- solo describe estos datos: no se toma como llave natural.
select count(*) as filas,
	(select count(*) from (
		select distinct ao_hechos, mes_hechos, fechahecho, horahecho,
			ao_inicio, mes_inicio, fechainicio, horainicio,
			delito, fiscalia, agencia, unidad_investigacion, categoria_delito,
			alcaldiahechos, municipio_hechos, colonia_datos, fgj_colonia_registro,
			longitud, latitud
		from limpio.carpetas) t) as combinaciones_distintas
from limpio.carpetas;