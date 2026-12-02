-- Etapa 3: formas normales y anomalías
/* sql 10 formas_normales.sql — Formas normales y anomalias de limpio.carpetas 

 Segun la Definicion 11.2.11 (3NF) y la Definicion 11.2.1 (BCNF) de Abiteboul,
 Hull y Vianu (1995), una DF X -> A viola 3NF y BCNF cuando X no es superllave
 y A no es primo. La unica llave candidata es {id_carpeta} (09_claves.sql), asi
 que delito, FechaInicio y FechaHecho no son superllave.
 Estas consultas comprueban en los datos lo que el documento afirma.
*/

-- 1. 1NF: todas las columnas son de un tipo simple (una celda, un valor).
select column_name, data_type
from information_schema.columns
where table_schema = 'limpio' and table_name = 'carpetas'
order by ordinal_position;

-- 2. 2NF: la llave {id_carpeta} tiene un solo atributo, asi que su unica parte
--    propia es el conjunto vacio. ∅ -> A solo se cumpliria si todas las filas
--    tuvieran el mismo valor en A: se espera mas de 1 valor distinto en cada atributo.
select
	count(distinct ao_hechos) as ao_hechos, count(distinct mes_hechos) as mes_hechos,
	count(distinct fechahecho) as fechahecho, count(distinct horahecho) as horahecho,
	count(distinct ao_inicio) as ao_inicio, count(distinct mes_inicio) as mes_inicio,
	count(distinct fechainicio) as fechainicio, count(distinct horainicio) as horainicio,
	count(distinct delito) as delito, count(distinct fiscalia) as fiscalia,
	count(distinct agencia) as agencia, count(distinct unidad_investigacion) as unidad_investigacion,
	count(distinct categoria_delito) as categoria_delito, count(distinct alcaldiahechos) as alcaldiahechos,
	count(distinct municipio_hechos) as municipio_hechos, count(distinct colonia_datos) as colonia_datos,
	count(distinct fgj_colonia_registro) as fgj_colonia_registro,
	count(distinct longitud) as longitud, count(distinct latitud) as latitud
from limpio.carpetas;

-- 3. 3NF y BCNF: los lados izquierdos de las tres DF no son superllave.
--    Si fueran superllave, los valores distintos serian iguales a filas.
select count(*) as filas,
	count(distinct delito) as delitos_distintos,
	count(distinct fechainicio) as fechas_inicio_distintas,
	count(distinct fechahecho) as fechas_hecho_distintas
from limpio.carpetas;

-- 4. Anomalia de actualizacion: la categoria de cada delito se repite en todas
--    sus carpetas. Cambiar la categoria de un delito obliga a modificar tantas
--    filas como carpetas tenga.
select delito, categoria_delito, count(*) as carpetas
from limpio.carpetas
group by delito, categoria_delito
order by carpetas desc
limit 3;

-- 5. Anomalia de borrado: delitos con una sola carpeta. Al borrar esa carpeta
--    se pierde la categoria del delito.
select count(*) as delitos_con_una_carpeta
from (
	select delito
	from limpio.carpetas
	group by delito
	having count(*) = 1
) t;

-- La anomalia de insercion no se mide con una consulta: no hay una tabla de
-- delitos donde registrar un delito nuevo sin crear una carpeta.