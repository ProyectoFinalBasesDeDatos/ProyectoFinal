-- Etapa 3: dependencias funcionales
-- dependencias funcionales
-- 1. delito -> categoria_delito
select count(*) as valores_x_que_violan
from (
	select delito
	from limpio.carpetas
	group by delito
	having count(distinct coalesce(categoria_delito, '<NULL>')) > 1
) t;

-- 2. FechaInicio -> ao_inicio, mes_inicio
select count(*) as valores_x_que_violan
from (
	select fechainicio
	from limpio.carpetas
	group by fechainicio
	having count(distinct ao_inicio) > 1
	or count(distinct mes_inicio) > 1
) t;

-- 3. FechaHecho -> ao_hechos, mes_hechos
select count(*) as valores_x_que_violan
from (
	select fechahecho
	from limpio.carpetas
	group by fechahecho
	having count(distinct ao_hechos) > 1
	or count(distinct mes_hechos) > 1
) t;

-- 4. agencia -> fiscalia
select count(*) as valores_x_que_violan
from (
	select agencia
	from limpio.carpetas
	group by agencia
	having count(distinct coalesce(fiscalia, '<NULL>')) > 1
) t;

-- 5. unidad_investigacion -> agencia (se excluyen las unidades NULL)
select count(*) as valores_x_que_violan
from (
	select unidad_investigacion
	from limpio.carpetas
	where unidad_investigacion is not null
	group by unidad_investigacion
	having count(distinct coalesce(agencia, '<NULL>')) > 1
) t;

-- 6. colonia_datos -> AlcaldiaHechos (se excluyen las colonias NULL)
select count(*) as valores_x_que_violan
from (
	select colonia_datos
	from limpio.carpetas
	where colonia_datos is not null
	group by colonia_datos
	having count(distinct coalesce(alcaldiahechos, '<NULL>')) > 1
) t;