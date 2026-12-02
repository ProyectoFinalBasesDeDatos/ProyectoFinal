-- Etapa 2: exploración de staging.carpetas
-- exploracion de datos

-- ver cantidad de datos registrados por a;o
select
	ao_inicio,
	count(*) as numero_de_datos,
	sum(count(*)) over () as total
from
	staging.carpetas
group by
	ao_inicio
order by
	ao_inicio;
--tenemos 808871 de 808871 estan completos 
--ver cuantos meses cuentan con registros dentro de cada a;o
select
	ao_inicio,
	count(distinct mes_inicio) as meses
from
	staging.carpetas
group by
	ao_inicio
order by
	ao_inicio;
-- ver que meses abarca el a;o incompleto
select
	ao_inicio,
	mes_inicio,
	count(mes_inicio) as datos
from
	staging.carpetas
where
	ao_inicio = '2019'
group by
	ao_inicio,
	mes_inicio
order by
	mes_inicio;
-- categorias de delito
select
	categoria_delito,
	count(*) as evento
from
	staging.carpetas
group by
	categoria_delito
order by
	evento desc;
-- ver los delitos mas frecuentes
select
	delito,
	count(delito) as cantidad
from
	staging.carpetas
group by
	delito
order by
	cantidad desc
limit 10;
-- ver la cantidad de delitos osurridos por a;o
select
	ao_hechos,
	count(ao_hechos) as cantidad_delitos
from
	staging.carpetas
group by
	ao_hechos
order by
	ao_hechos desc;
-- arroja la fila null, pero el count quita los null asi que tenemos
-- detro del dataset eventos que no cuentan con a;o
--vemos cuantos delitos no tienen a;o en el que ocurrio los hechos
select
	ao_hechos,
	count(*) as cantidad_delitos
from
	staging.carpetas
where
	ao_hechos is null
group by
	ao_hechos
order by
	ao_hechos;
--arroja 198 datos, es decir si no hay a;o de hechos, no hay
--mes_hechos, FechaHecho y HoraHecho
-- buscamos eventos cuyas coordenadas del evento no esten registradas pero si el municipio
select
	count (latitud) as eventos_sin_coord
from
	staging.carpetas
where
	longitud = '0'
	and latitud = '0'
	and municipio_hechos is not null;
--arroja 11552
--ahora vemos cuatos eventos no tienen corrdenadas y municipio puede ser null
select
	count (latitud) as eventos_sin_coord
from
	staging.carpetas
where
	longitud = '0'
	and latitud = '0';
--arroja 31335
-- tenemos eventos que no cuentan ni con coordenadas ni municipio
-- revisamos si cuentan con alcaldia esos eventos donde no conocemos la latitud ni longitud
select
	(AlcaldiaHechos is not null) as tiene_alcaldia,
	(municipio_hechos is not null) as tiene_municipio,
	count(*)
from
	staging.carpetas
where
	longitud = '0'
	and latitud = '0'
group by
	AlcaldiaHechos is not null,
	municipio_hechos is not null;
-- tenemos eventos donde no conocemos la alcaldia pero si el municipio (8659)
-- casos donde conodemos la alcaldia pero no el municipio (19783)
--- y casos donde conocemos amnbos (2893)
-- entonces dentro de los 31335 casos donde longitud y latitud son 0, se conoce su alcaldia o su municipio
-- vemos si conocemos la colonia de los datos que tienen latitud y longitud cero
select
	(colonia_datos is not null) as tiene_colonia,
	count(*)
from
	staging.carpetas
where
	longitud = '0'
	and latitud = '0'
group by
	(colonia_datos is not null);
-- ninguna tiene colonia
-- verifiquemos lo anterior con la colonia de registro
select
	(fgj_colonia_registro is not null) as tiene_colonia_fgj,
	count(*)
from
	staging.carpetas
where
	longitud = '0'
	and latitud = '0'
group by
	(fgj_colonia_registro is not null);
-- solo se conocen 81 de 31335
-- vemos el patron que siguen alcaldias y municipios para ver si podremos rellenar posteriormente
select
	AlcaldiaHechos,
	municipio_hechos,
	count(*)
from
	staging.carpetas
where
	AlcaldiaHechos is not null
	and municipio_hechos is not null
group by
	AlcaldiaHechos,
	municipio_hechos
order by
	count(*) desc;
-- arroja GUSTAVO A. MADERO con GUSTAVO A. MADERO con 80,097 coindicencias 
-- reviasamos cuantos datos cumplen cada condicion observada en la querry anterior
select
	count(municipio_hechos) as municipio_no_nulo,
	count(*) filter (
where
	AlcaldiaHechos is not null
	and municipio_hechos is not null) as ambos,
	count(*) filter (
where
	AlcaldiaHechos is null
	and municipio_hechos is not null) as solo_municipio,
	count(*) filter (
where
	AlcaldiaHechos is null) as alcaldia_nula
from
	staging.carpetas;
-- coindice, con la consulta anterior, 80097 en ambos, entonces tenemos qu todos los municipios,
-- GUSTAVO A. MADERO cuenta con alcaldia GUSTAVO A. MADERO y solo 2893 de esos tienen latitud y longitud 0
--vemos si hay filas con solo una de las dos coordenadas en '0'
select
	count(*)
from
	staging.carpetas
where
	(longitud = '0') <> (latitud = '0');
--ninguna
-- vemos cuantos valores nulos cuenta cada columna 
select
	count(*) - count(HoraHecho) as HoraHecho_nulos,
	count(*) - count(ao_inicio) as ao_inicio_nulos,
	count(*) - count(mes_inicio) as mes_inicio_nulos,
	count(*) - count(FechaInicio) as FechaInicio_nulos,
	count(*) - count(ao_hechos) as ao_hechos_nulos,
	count(*) - count(mes_hechos) as mes_hechos_nulos,
	count(*) - count(FechaHecho) as fechahecho_nulos,
	count(*) - count(HoraInicio) as HoraInicio_nulos,
	count(*) - count(delito) as delito_nulos,
	count(*) - count(fiscalia) as fiscalia_nulos,
	count(*) - count(agencia) as agencia_nulos,
	count(*) - count(unidad_investigacion) as unidad_investigacion_nulos,
	count(*) - count(categoria_delito) as categoria_delito_nulos,
	count(*) - count(AlcaldiaHechos) as AlcaldiaHechos_nulos,
	count(*) - count(municipio_hechos) as municipio_hechos_nulos,
	count(*) - count(colonia_datos) as colonia_datos_nulos,
	count(*) - count(fgj_colonia_registro) as fgj_colonia_registro_nulos,
	count(*) - count(longitud) as longitud_nulos,
	count(*) - count(latitud) as latitud_nulos
from
	staging.carpetas;
-- latitud y longitud arrojaron 0 porque sus datos faltantes no estan etiquetados como null sino como 0
-- Vemos si de las 198 sin fecha son las mismas en las 4 columnas
select
	count(*)
from
	staging.carpetas
where
	ao_hechos is null
	and mes_hechos is null
	and FechaHecho is null
	and HoraHecho is null;
--si son
-- Comprobamos si se pueden convertir todos los valores
select
	count(HoraHecho::time),
	count(HoraInicio::time),
	count(longitud::numeric),
	count(latitud::numeric),
	count(ao_hechos::integer),
	count(ao_inicio::integer)
from
	staging.carpetas;
-- no arrojo error, si se puede
--comprobamos si las columnas de año y mes de inicio coinciden con FechaInicio
select
	count(*)
from
	staging.carpetas
where
	ao_inicio::integer <> extract(year from FechaInicio::date);
-- regresa 0, coinciden
--- vemos que fechas cuando se abrio la capeta de investigacion fue anterior a la fecha de hecho
select
	count(*)
from
	staging.carpetas
where
	FechaHecho::date > FechaInicio::date;
-- dio 91 casos, es decir tenemos errores de captura de datos desde el csv
-- verificamos si el a;o de los hechos coincide con el a;o de lafehca del hecho
select
	count(*)
from
	staging.carpetas
where
	ao_hechos::integer <> extract(year from FechaHecho::date);
-- regresa 0, no hay errores de captura
-- vemos si tenemos coordenadas validas fuera de la zona de CDMX
-- Coordenadas extremas de CDMX (PAOT, https://paot.org.mx/centro/inegi/ambdf/condic.html):
--   latitud  19°03' a 19°36' N  ->  19.05 a 19.60
--   longitud 98°57' a 99°22' O  ->  -99.3667 a -98.95  (se usa -99.37 redondeado)
-- redondeamos la latitud y longitud a latitud 19 a 20 y longitud de -100 a -98 para buscar valores
-- absurdos
select
	count(*)
from
	staging.carpetas
where
	longitud <> '0'
	and (longitud::numeric not between -100 and -98
		or latitud::numeric not between 19 and 20);
-- Dio 1 tenemos una coordenada mal capturada o es un mnicipio fuera del rengo de cdmx
-- vemos que evento corresponde esa coordenada
select
	delito,
	fiscalia,
	AlcaldiaHechos,
	municipio_hechos,
	colonia_datos,
	longitud,
	latitud,
	FechaInicio
from
	staging.carpetas
where
	longitud <> '0'
	and (longitud::numeric not between -100 and -98
		or latitud::numeric not between 19 and 20);
--corresponde a AZACAPOTZALCO que forma parte de la ciudad, lo cual entonces es un error de captura
-- la latitud anotada es 9.48654899875748 y dado a la consistencia reemplzar por latutud null
-- vemos si tenemos filas duplicadas 
with duplicados as (
select
		count(*) as n
from
		staging.carpetas
group by
		ao_hechos,
	mes_hechos,
	FechaHecho,
	HoraHecho,
	ao_inicio,
	mes_inicio,
		FechaInicio,
	HoraInicio,
	delito,
	fiscalia,
	agencia,
	unidad_investigacion,
		categoria_delito,
	AlcaldiaHechos,
	municipio_hechos,
	colonia_datos,
		fgj_colonia_registro,
	longitud,
	latitud
having
		count(*) > 1
)
select
	count(*) as grupos_duplicados,
	sum(n) as filas_involucradas
from
	duplicados;
-- regresa 0, no hay duplicados
-- buscamos eventos por alcaldia
select
	AlcaldiaHechos,
	count(*)
from
	staging.carpetas
group by
	AlcaldiaHechos
order by
	AlcaldiaHechos desc;
-- nos arrojo que tenemos 8664  sin alcaldia que es lo que ya habiamos visto antes 

--verficamos si esos eventos sin alcaldia corresponden a fuera de la cdmx
select
	municipio_hechos,
	count(*)
from
	staging.carpetas
where
	AlcaldiaHechos is null
group by
	1
order by
	2 desc;
--arroja municipios que estan a las afueras de la cdmx ya que vimos que por ejemplo GUSTAVO A.MADERO
--Verficamos si estan las 16 alcaldias de la CDMX 
select
	AlcaldiaHechos,
	count(*) as eventos
from
	staging.carpetas
where
	AlcaldiaHechos is not null
group by
	AlcaldiaHechos
order by
	eventos;
-- Arrojan las 16 alcaldia de la cdmx 

