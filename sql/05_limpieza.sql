-- Etapa 2: limpieza de staging a limpio.carpetas
--limpieza
/* Con base al sql 04 y lo que arrojaron las consultas anteriores
 * Se eliminaran 198 filas sin fecha del hecho. En ellas ao_hechos, mes_hechos, FechaHecho y HoraHecho son NULL a la vez. 
 * Sin saber cuándo ocurrió el hecho no se puede ubicar en el tiempo, y la fila no sirve para ningún análisis. 
 * Se eliminaran 91 filas cuya FechaHecho es posterior a FechaInicio. Una carpeta de investigación no puede abrirse antes de que ocurra el hecho, 
 * así que es un error de captura, y no hay forma de saber cuál de las dos fechas es la correcta. 
 * Estas 91 no se traslapan con las 198, porque las 198 tienen FechaHecho en NULL y no entran en la comparación.
 * Las coordenadas en '0' (31,335 filas) se pasan a NULL, tanto latitud como longitud. 
 * El 0 no es una ubicación real (caería en el océano), es la forma en que el CSV marca que no hay coordenada. 
 * La fila se conserva porque todavía tiene delito, fecha y alcaldía o municipio. No se imputan coordenadas: 
 * ninguna de esas filas tiene colonia_datos y solo 81 tienen fgj_colonia_registro.
 * Una fila de Azcapotzalco con latitud 9.4865 también se pasa a NULL (latitud y longitud). Probablemente le falta el 1 inicial (19.4865), 
 * pero no se corrige para no inventar un dato que el CSV no trae. El rango válido es longitud entre -100 y -98 y latitud entre 19 y 20, 
 * un margen amplio alrededor de CDMX (límites según la PAOT: latitud 19.05 a 19.60 y longitud -99.37 a -98.95). Es un filtro de sanidad y no el límite oficial. 
 * La latitud y la longitud se anulan siempre juntas, nunca solo una.
 * municipio_hechos se conserva tal cual. En Gustavo A. Madero repite el valor de AlcaldiaHechos (80,097 filas). No es un error de captura sino una redundancia, 
 * y anularla sería una interpretación nuestra. Se trata en la normalización (Etapa 3).
 * Se conservan los hechos fuera de CDMX (8,664 filas con municipio y sin alcaldía). 
 * AlcaldiaHechos queda en NULL. Son carpetas abiertas por la fiscalía de CDMX con hechos en municipios vecinos. 
 * De ellas, 8,659 ni siquiera tienen coordenadas, así que no hay evidencia de que estén mal asignadas, y borrarlas cambiaría lo que el dataset representa.
 * Se conservan los hechos anteriores a 2016 (ao_hechos desde 1906). La carpeta se define por FechaInicio (enero 2016 a junio 2019), 
 * y un hecho antiguo denunciado después es pasable (denuncia tardía).
 * Los datos de staging son todos text. Aquí se convierten a date, time, integer y numeric para poder ordenar, restar fechas y usar funciones de ventana. 
 * Los meses vienen como nombre y se dejan como text.
 * Se creara id_carpeta como llave primaria (PK), porque el dataset no trae identificador y ninguna combinación de columnas es única de forma confiable.
*/

-- PASO 1. Esquema y tabla destino
-- Borra el esquema limpio si ya existía, para poder correr el script desde cero.
drop schema if exists limpio cascade;
-- Crea el esquema donde vivirá la tabla limpia, separado de staging.
create schema limpio;
-- Crea la tabla limpia con los tipos correctos y las reglas de integridad.
create table limpio.carpetas (
	id_carpeta bigint generated always as identity primary key,
	ao_hechos integer not null,
	mes_hechos text not null,
	fechahecho date not null,
	horahecho time not null,
	ao_inicio integer not null,
	mes_inicio text not null,
	fechainicio date not null,
	horainicio time not null,
	-- Columnas de texto que pueden venir vacías (NULL) en el dataset.
	delito text,
	fiscalia text,
	agencia text,
	unidad_investigacion text,
	categoria_delito text,
	alcaldiahechos text,
	municipio_hechos text,
	colonia_datos text,
	fgj_colonia_registro text,
	longitud numeric,
	latitud numeric,
	-- Regla de integridad: una coordenada nunca queda sola; o están las dos o ninguna.
	constraint coordenadas_juntas check ((longitud is null) = (latitud is null)),
	-- Regla de integridad: la carpeta no puede abrirse antes del hecho.
	constraint hecho_antes_de_inicio check (fechahecho <= fechainicio)
);

-- PASO 2. Carga con limpieza (staging -> limpio)
-- Inserta en limpio.carpetas el resultado del SELECT de abajo.
insert
	into
	limpio.carpetas (
	ao_hechos,
	mes_hechos,
	fechahecho,
	horahecho,
	ao_inicio,
	mes_inicio,
	fechainicio,
	horainicio,
	delito,
	fiscalia,
	agencia,
	unidad_investigacion,
	categoria_delito,
	alcaldiahechos,
	municipio_hechos,
	colonia_datos,
	fgj_colonia_registro,
	longitud,
	latitud
)
select
	-- "::tipo" convierte el texto de staging al tipo correcto.
	ao_hechos::integer,
	-- Los meses son nombres ("Enero"...) y se dejan como texto.
	mes_hechos,
	fechahecho::date,
	horahecho::time,
	ao_inicio::integer,
	mes_inicio,
	fechainicio::date,
	horainicio::time,
	-- Estas columnas pasan sin cambios, ya vienen como texto (alcaldiahechos y
	-- municipio_hechos se conservan tal cual).
	delito,
	fiscalia,
	agencia,
	unidad_investigacion,
	categoria_delito,
	alcaldiahechos,
	municipio_hechos,
	colonia_datos,
	fgj_colonia_registro,
	-- si la coordenada es '0' o está fuera del rango válido, devuelve NULL; 
	-- si no, devuelve el valor convertido a número.
	-- La condición es la misma para longitud y latitud, así siempre quedan juntas.
	case
		when longitud = '0'
		or latitud = '0'
		or longitud::numeric not between -100 and -98
		or latitud::numeric not between 19 and 20 then null
		else longitud::numeric
	end,
	case
		when longitud = '0'
		or latitud = '0'
		or longitud::numeric not between -100 and -98
		or latitud::numeric not between 19 and 20 then null
		else latitud::numeric
	end
from
	-- Origen: la tabla cruda. Solo se lee, nunca se modifica.
	staging.carpetas
where
	-- Deja fuera las 198 filas sin fecha del hecho.
	fechahecho is not null
	-- Deja fuera las 91 filas con hecho posterior al inicio de la carpeta.
	and fechahecho::date <= fechainicio::date;