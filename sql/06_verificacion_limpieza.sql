-- Etapa 2: verificación de la limpieza
-- verificación de limpieza
-- Comprueba que limpio.carpetas quedó como limpio tras las decisiones de 05_limpieza.sql.

-- 1. Total de filas.
select count(*) as filas_limpio from limpio.carpetas;
-- Arrojo 808582 filas que eran las esperadas tras las eliminaciones

-- 2. Filas eliminadas respecto a staging.
select
	(select count(*) from staging.carpetas) - (select count(*) from limpio.carpetas) as eliminadas;
-- Resultado obtenido: arrojo 289 filas que eran las esperadas de las 198 + 91 que se eliminaron

-- 3. Filas con coordenadas en NULL. 
select count(*) as sin_coordenadas from limpio.carpetas where longitud is null;
-- Resultado obtenido: 31253

-- 4. ¿Hay coordenadas donde solo una de sus coordenadas sea 0?
select count(*) from limpio.carpetas where (longitud is null) <> (latitud is null);
-- Resultado obtenido:arrojo 0 

-- 5. Rango de las coordenadas válidas.
select min(longitud), max(longitud), min(latitud), max(latitud) from limpio.carpetas;
-- Resultado obtenido: arrojo las coordenadas dentro de la CDMX y alrededores

-- 6. Hecho posterior al inicio.
select count(*) from limpio.carpetas where fechahecho > fechainicio;
-- Resultado obtenido: 0

-- 7. Filas sin fecha del hecho.
select count(*) from limpio.carpetas where fechahecho is null;
-- Resultado obtenido: 0

-- 8. Se conservó municipio_hechos en Gustavo A. Madero. 
select count(*) from limpio.carpetas
where alcaldiahechos is not null and municipio_hechos is not null;
-- Resultado obtenido: 80081

-- 9. Se conservaron los hechos fuera de CDMX. 
select count(*) from limpio.carpetas
where alcaldiahechos is null and municipio_hechos is not null;
-- Resultado obtenido:8651

-- 10. Hechos anteriores a 2016 conservados (denuncias tardías). Solo informativo.
select count(*) from limpio.carpetas where ao_hechos < 2016;
-- Resultado obtenido: 26116

-- 11. Cobertura final por FechaInicio. 
select min(fechainicio), max(fechainicio) from limpio.carpetas;
-- Resultado obtenido: enero 2016 a junio 2019

-- 12. Nulos por columna en la tabla limpia (para el README)
select
	count(*) - count(delito) as delito_nulos,
	count(*) - count(fiscalia) as fiscalia_nulos,
	count(*) - count(agencia) as agencia_nulos,
	count(*) - count(unidad_investigacion) as unidad_investigacion_nulos,
	count(*) - count(categoria_delito) as categoria_delito_nulos,
	count(*) - count(alcaldiahechos) as alcaldiahechos_nulos,
	count(*) - count(municipio_hechos) as municipio_hechos_nulos,
	count(*) - count(colonia_datos) as colonia_datos_nulos,
	count(*) - count(fgj_colonia_registro) as fgj_colonia_registro_nulos,
	count(*) - count(longitud) as longitud_nulos,
	count(*) - count(latitud) as latitud_nulos
from
	limpio.carpetas;
-- Resultado obtenido:
/*
 * delito_nulos 0
 * fiscalia_nulos 0
 * agencia_nulos 0
 * unidad_investigacion_nulos 224
 * categoria_delito_nulos 0
 * alcaldiahechos_nulos 8651
 * municipio_hechos_nulos 719850
 * colonia_datos_nulos 33865
 * fgj_colonia_registro_nulos 32007
 * longitud_nulos 31253
 * latitud_nulos 31253
 */