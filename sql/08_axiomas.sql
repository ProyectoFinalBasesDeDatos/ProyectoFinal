-- Etapa 3: axiomas de Armstrong
/*AXIOMAS DE ARMSTRONG: COMPROBACION DE DF DERIVADAS

Segun el Teorema 8.2.11 (Abiteboul, Hull y Vianu, 1995), las reglas FD1 (reflexividad),
FD2 (aumento) y FD3 (transitividad) son solidas: toda DF que se prueba con ellas a partir de
un conjunto de DF ciertas tambien es cierta. Las tres DF de abajo se derivaron en el
documento de normalizacion (Paso 2) a partir de:

  delito -> categoria_delito
  FechaInicio -> ao_inicio, mes_inicio
  FechaHecho -> ao_hechos, mes_hechos

Estas consultas no prueban nada nuevo: confirman que las reglas y los datos concuerdan.
Resultado esperado en las tres: 0 (ningun valor de X viola la DF).
*/

-- 1. FechaInicio -> ao_inicio
--    Prueba: s1 FechaInicio -> ao_inicio, mes_inicio (esta en el conjunto);
--            s2 ao_inicio, mes_inicio -> ao_inicio (FD1);
--            s3 FechaInicio -> ao_inicio (FD3 con s1 y s2).
select count(*) as valores_x_que_violan
from (
	select fechainicio
	from limpio.carpetas
	group by fechainicio
	having count(distinct ao_inicio) > 1
) t;

-- 2. (delito, fiscalia) -> categoria_delito
--    Prueba: s1 delito -> categoria_delito (esta en el conjunto);
--            s2 delito, fiscalia -> categoria_delito, fiscalia (FD2 con Z = fiscalia);
--            s3 categoria_delito, fiscalia -> categoria_delito (FD1);
--            s4 delito, fiscalia -> categoria_delito (FD3 con s2 y s3).
select count(*) as valores_x_que_violan
from (
	select delito, fiscalia
	from limpio.carpetas
	group by delito, fiscalia
	having count(distinct categoria_delito) > 1
) t;

-- 3. FechaHecho -> ao_hechos
--    Prueba: s1 FechaHecho -> ao_hechos, mes_hechos (esta en el conjunto);
--            s2 ao_hechos, mes_hechos -> ao_hechos (FD1);
--            s3 FechaHecho -> ao_hechos (FD3 con s1 y s2).
select count(*) as valores_x_que_violan
from (
	select fechahecho
	from limpio.carpetas
	group by fechahecho
	having count(distinct ao_hechos) > 1
) t;