-- Etapa 2: carga del CSV a staging
/*
 03_carga.sql — Carga del CSV a staging.carpetas
NOTA: Correr una sola vez sobre staging.carpetas vacía

 Fuente: https://datos.cdmx.gob.mx/dataset/carpetas-de-investigacion-pgj-cdmx
 Archivo: da_carpetas-de-investigacion-pgj-cdmx_4.csv (808,871 filas, 19 columnas).
 El CSV no se sube al repo (.gitignore); hay que descargarlo del enlace.

 Antes de correr:
   1. Haber ejecutado 02_staging.sql (crea staging.carpetas con 19 columnas de texto).
   2. Copiar el CSV a una carpeta que el servidor PostgreSQL pueda leer
      y ajustar la ruta de abajo (con / y no con \, aunque sea Windows).
   3. Usar un usuario con permiso de lectura de archivos del servidor
      (superusuario o miembro de pg_read_server_files).
*/

-- Carga el CSV completo. Todo entra como texto.
--   format csv    -> archivo separado por comas, con comillas CSV
--   header true   -> la primera línea son los nombres de columna, se omite
--   null 'NA'     -> el texto NA del dataset se guarda como NULL
--   encoding UTF8 -> acentos y ñ se leen bien
copy staging.carpetas
from 'C:/temp/da_carpetas-de-investigacion-pgj-cdmx_4.csv'
with (format csv, header true, null 'NA', encoding 'UTF8');

-- Verificación: debe dar 808871.
select count(*) as filas_staging from staging.carpetas;