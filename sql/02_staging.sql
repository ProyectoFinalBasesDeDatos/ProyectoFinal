-- Etapa 2: crea staging y carga datos
CREATE TABLE staging.carpetas (
    ao_hechos text,
    mes_hechos text,
    FechaHecho text,
    HoraHecho text,
    ao_inicio text,
    mes_inicio text,
    FechaInicio text,
    HoraInicio text,
    delito text,
    fiscalia text,
    agencia text,
    unidad_investigacion text,
    categoria_delito text,
    AlcaldiaHechos text,
    municipio_hechos text,
    colonia_datos text,
    fgj_colonia_registro text,
    longitud text,
    latitud text
);