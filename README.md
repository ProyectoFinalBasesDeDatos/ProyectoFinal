**Ricardo Alonso Valenzuela Vázquez · CU: 222726**

# Carpetas de investigación de la FGJ CDMX: proyecto final de Bases de Datos

Proyecto final del curso de Bases de Datos (ITAM, Primavera 2026), hecho de forma individual. Se limpia, normaliza hasta 4NF y consulta el dataset de carpetas de investigación de la Fiscalía General de Justicia de la Ciudad de México usando **PostgreSQL**, y se expone con una API REST en **FastAPI**. Todo el trabajo de datos (carga, limpieza, normalización y consultas) está escrito en SQL, en los scripts numerados de la carpeta `sql/`.

## Contenido

1. [Descripción del conjunto de datos](#1-descripción-del-conjunto-de-datos)
2. [Estructura del repositorio](#2-estructura-del-repositorio)
3. [Cómo reproducirlo](#3-cómo-reproducirlo)
4. [Etapa 2: limpieza y carga](#4-etapa-2-limpieza-y-carga)
5. [Etapa 3: normalización](#5-etapa-3-normalización)
6. [Etapa 4: análisis de resultados](#6-etapa-4-análisis-de-resultados)
7. [Etapa 5: API REST con FastAPI](#7-etapa-5-api-rest-con-fastapi)
8. [Consideraciones éticas](#8-consideraciones-éticas)

---

## 1. Descripción del conjunto de datos

- **Enlace al conjunto de datos original:** [Carpetas de investigación PGJ CDMX](https://datos.cdmx.gob.mx/dataset/carpetas-de-investigacion-pgj-cdmx) (Portal de Datos Abiertos de la Ciudad de México).
- **Resumen.** Cada fila es una carpeta de investigación abierta por la fiscalía de la Ciudad de México. Trae la fecha y la hora del hecho y de la apertura de la carpeta, el delito y su categoría, la fiscalía, la agencia y la unidad que la atienden, y el lugar del hecho (alcaldía o municipio, colonia y coordenadas). No trae información de personas.
- **Origen y autoría.** La información la genera la Fiscalía General de Justicia de la Ciudad de México (antes Procuraduría General de Justicia, PGJ) y se publica en el portal de datos abiertos de la Ciudad de México, que opera la Agencia Digital de Innovación Pública.
- **Justificación.** Es información pública sobre denuncias en la capital, publicada como dato abierto para que se pueda consultar y analizar. Para este proyecto interesa porque es un dataset real, grande y plano (una sola tabla ancha con mucha repetición), así que es un buen punto de partida para normalizarlo, y porque permite preguntar qué delitos ocurren, cuándo y dónde, y qué tan rápido se abren las carpetas.
- **Disponibilidad y acceso.** Se descarga como CSV desde el portal indicado arriba. El CSV no está en el repositorio por su tamaño.
- **Periodicidad de actualización.** La fuente la mantiene la fiscalía y se actualiza de forma periódica, pero no se confirmó una frecuencia exacta en el portal. El archivo que se usa es una descarga fija que llega hasta el 30 de junio de 2019, y no se actualiza dentro del proyecto.
- **Dimensiones.** 808,871 filas y 19 columnas en el CSV original. Después de la limpieza quedan 808,582 filas (y se agrega una llave sustituta, `id_carpeta`).

### Diccionario de datos

Las columnas del CSV llegan con nombres sin la letra ñ (por ejemplo `ao_hechos` por "año"); se conservan así en todas las tablas.

| Columna | Tipo en `limpio` | Significado |
| --- | --- | --- |
| `ao_hechos` | entero | Año en que ocurrió el hecho |
| `mes_hechos` | texto | Mes en que ocurrió el hecho (nombre del mes) |
| `fechahecho` | fecha | Fecha en que ocurrió el hecho |
| `horahecho` | hora | Hora en que ocurrió el hecho |
| `ao_inicio` | entero | Año en que se abrió la carpeta |
| `mes_inicio` | texto | Mes en que se abrió la carpeta |
| `fechainicio` | fecha | Fecha de apertura de la carpeta |
| `horainicio` | hora | Hora de apertura de la carpeta |
| `delito` | texto | Delito que se investiga (274 valores distintos) |
| `categoria_delito` | texto | Categoría a la que pertenece el delito (16 valores) |
| `fiscalia` | texto | Fiscalía que atiende la carpeta (34 valores) |
| `agencia` | texto | Agencia del Ministerio Público (154 valores) |
| `unidad_investigacion` | texto | Unidad de investigación (86 valores) |
| `alcaldiahechos` | texto | Alcaldía donde ocurrió el hecho (16 valores); `NULL` si el hecho fue fuera de la Ciudad de México |
| `municipio_hechos` | texto | Municipio donde ocurrió el hecho; se llena para hechos fuera de la ciudad |
| `colonia_datos` | texto | Colonia del hecho según los datos (1,723 valores) |
| `fgj_colonia_registro` | texto | Colonia del hecho según el registro de la fiscalía (1,647 valores) |
| `longitud` | numérico | Longitud geográfica del hecho |
| `latitud` | numérico | Latitud geográfica del hecho |

### Tipos de variables

- **Variables cuantitativas:** `longitud` y `latitud` (continuas). `ao_hechos` y `ao_inicio` son numéricas, pero se usan como el año de un periodo. Las consultas de la Etapa 4 agregan además `rezago_dias`, la diferencia en días entre la apertura y el hecho.
- **Variables cualitativas:** `mes_hechos`, `mes_inicio`, `delito`, `categoria_delito`, `fiscalia`, `agencia`, `unidad_investigacion`, `alcaldiahechos`, `municipio_hechos`, `colonia_datos` y `fgj_colonia_registro`.
- **Texto no estructurado:** no hay. No existe ninguna columna con descripciones ni texto libre; las columnas de texto son etiquetas de un catálogo (nombres de delitos, fiscalías, colonias).
- **Series temporales:** `fechahecho` y `horahecho` (cuándo ocurrió el hecho), `fechainicio` y `horainicio` (cuándo se abrió la carpeta), y sus años y meses (`ao_hechos`, `mes_hechos`, `ao_inicio`, `mes_inicio`). La fecha del hecho va de 1906 a junio de 2019, y la de apertura, de enero de 2016 a junio de 2019.

### Visión estratégica

**Objetivo.** Caracterizar las carpetas de investigación de la Ciudad de México entre enero de 2016 y junio de 2019: qué delitos ocurren, cuándo y dónde, con énfasis en los delitos graves por alcaldía y en cuánto tarda la fiscalía en abrir la carpeta después del hecho.

**Cómo se implementa.** Todo se hace en SQL sobre el esquema normalizado: se carga el CSV a `staging`, se limpia a `limpio`, se normaliza a `normalizado` y se consulta mediante la vista `normalizado.carpetas_analisis`, que agrega columnas calculadas. El análisis son 11 preguntas con funciones de ventana, y la API de la Etapa 5 permite leer y modificar las tablas normalizadas. Como el dataset no trae población, todo se mide con conteos y proporciones, no con tasas por habitante.

---

## 2. Estructura del repositorio

```
.
├── README.md
├── data/                     el CSV original (no se sube a git)
├── scripts/
│   └── cargar_csv.py                                     carga el CSV desde Python (alternativa a 03)
├── sql/
│   ├── 01_crear_base.sql                                 crea la base
│   ├── 02_staging.sql                                    esquema staging
│   ├── 03_carga.sql                                      carga del CSV
│   ├── 04_exploracion.sql                                exploración de los datos crudos
│   ├── 05_limpieza.sql                                   construye limpio.carpetas
│   ├── 06_verificacion_limpieza.sql                      comprobaciones de la limpieza
│   ├── 07_dependencias_funcionales.sql                   Paso 1: dependencias funcionales
│   ├── 08_axiomas.sql                                    Paso 2: axiomas de Armstrong
│   ├── 09_clausura_de_atributos_y_claves_candidatas.sql  Paso 3: clausuras y llaves candidatas
│   ├── 10_1nf_2nf_3nf_anomalias.sql                      Paso 4: 1NF a BCNF y anomalías
│   ├── 11_descomposicion.sql                             Paso 5: descomposición sin pérdida
│   ├── 12_multivaluadas.sql                              Paso 6: dependencias multivaluadas y 4NF
│   ├── 13_esquema_final.sql                              Paso 7: esquema normalizado, carga y vistas
│   └── 14_analisis.sql                                   Etapa 4: las 11 consultas de análisis
├── api/
│   ├── main.py               API REST (FastAPI)
│   └── requirements.txt      dependencias de Python
└── docs/
    ├── Etapa3_Normalizacion.pdf
    ├── Etapa4_Analisis.pdf
    └── esquema_normalizado.png
```

## 3. Cómo reproducirlo

Requisitos: PostgreSQL 16 (o similar), un cliente SQL (DBeaver o `psql`) y Python 3.9 o superior para la API.

1. Crear la base de datos y el esquema `staging` (`sql/01_crear_base.sql` y `sql/02_staging.sql`) y descargar el CSV del portal.
2. Cargar el CSV en `staging.carpetas` con `sql/03_carga.sql` (poniendo la ruta del CSV de la máquina local), o con `scripts/cargar_csv.py` si no se tiene `psql`.
3. Ejecutar el resto de los scripts de `sql/` en orden numérico (`sql/04_exploracion.sql` a `sql/14_analisis.sql`).
4. Los scripts `sql/05_limpieza.sql`, `sql/13_esquema_final.sql` y `sql/14_analisis.sql` se pueden volver a correr completos: borran y reconstruyen sus objetos. `staging.carpetas` nunca se modifica.
5. Para la API, ver la [Etapa 5](#7-etapa-5-api-rest-con-fastapi).

Esquemas de la base de datos:

| Esquema | Contenido |
| --- | --- |
| `staging` | El CSV tal como llegó (`staging.carpetas`, todas las columnas de texto). No se modifica. |
| `limpio` | La tabla ancha ya limpia (`limpio.carpetas`, 808,582 filas). |
| `normalizado` | El diseño final en 4NF: cuatro tablas y las vistas `carpetas_completas` y `carpetas_analisis`. |

---

## 4. Etapa 2: limpieza y carga

### Scripts

| Script | Qué hace |
| --- | --- |
| `sql/01_crear_base.sql` | Crea la base de datos del proyecto. |
| `sql/02_staging.sql` | Crea el esquema `staging` y la tabla `staging.carpetas` con las 19 columnas como texto. |
| `sql/03_carga.sql` | Carga el CSV en `staging.carpetas` con `COPY`. |
| `sql/04_exploracion.sql` | Análisis exploratorio de los datos crudos: fechas, nulos, coordenadas, duplicados e inconsistencias. |
| `sql/05_limpieza.sql` | Construye `limpio.carpetas` aplicando las decisiones de limpieza en un solo `INSERT ... SELECT`. |
| `sql/06_verificacion_limpieza.sql` | Comprueba que la tabla limpia quedó como dicen las decisiones de limpieza. |
| `scripts/cargar_csv.py` | Carga el CSV en `staging.carpetas` desde Python; sirve cuando no se tiene `psql`. |

### Pasos de la carga

1. Se crea la base y el esquema `staging` con la tabla `staging.carpetas`, con las 19 columnas del CSV como texto, para que la carga no falle por tipos.
2. Se carga el CSV con `COPY ... (FORMAT csv, HEADER true, NULL 'NA')`: así `'NA'` se convierte en `NULL` desde la carga.
3. Se comprueba que `staging.carpetas` tenga las 808,871 filas del CSV.
4. La limpieza ocurre en un solo `INSERT ... SELECT` que construye `limpio.carpetas` con los tipos correctos (fechas, horas, números) y le agrega la llave `id_carpeta`.

### Resultados del análisis exploratorio

Se hizo con consultas SQL sobre `staging.carpetas` (`sql/04_exploracion.sql`).

| Punto | Resultado |
| --- | --- |
| **Atributos con valores únicos** | Ninguna de las 19 columnas tiene un valor distinto en cada fila (la que más tiene es `latitud`, con 614,001 valores distintos). Por eso se agrega una llave sustituta, `id_carpeta`. |
| **Rango de fechas** | Fecha de apertura: del 2016-01-01 al 2019-06-30. Fecha del hecho: del 1906-06-02 al 2019-06-30. |
| **Estadísticas numéricas** | Sin contar los ceros, la latitud va de 9.4865 a 19.6115 (promedio 19.3885) y la longitud de -99.3428 a -98.9226 (promedio -99.1375). El valor mínimo de latitud es un error de captura (una fila). |
| **Duplicados categóricos** | No hay variantes del mismo nombre: pasar a mayúsculas y quitar espacios deja el mismo número de valores en `delito` (274), `fiscalia` (34) y `colonia_datos` (1,723). Cada delito pertenece a una sola categoría. No hay filas duplicadas en las 19 columnas. |
| **Columnas redundantes** | `ao_hechos` y `mes_hechos` salen de `fechahecho` (0 discrepancias), y `ao_inicio` y `mes_inicio`, de `fechainicio` (0 discrepancias). En Gustavo A. Madero, `municipio_hechos` repite la alcaldía (80,097 filas). `colonia_datos` y `fgj_colonia_registro` son distintas en la mayoría de las filas donde existen ambas (611,339 de 774,093). Se conservan y la redundancia se resuelve en la normalización. |
| **Distribución categórica** | 16 categorías: "Delito de bajo impacto" tiene 633,851 filas (78.4 %), "Hecho no delictivo" 53,112 y "Robo de vehículo con y sin violencia" 42,699. 16 alcaldías: Cuauhtémoc (131,397), Iztapalapa (119,926) y Gustavo A. Madero (80,097) son las de más carpetas. |
| **Valores nulos** | Ver la tabla siguiente. Latitud y longitud no traen `NULL`, traen `0` cuando falta el dato (31,335 filas). |
| **Inconsistencias** | 198 filas sin fecha ni hora del hecho; 91 filas con fecha del hecho posterior a la de apertura; 31,335 filas con coordenadas en 0; 1 fila con latitud fuera de la ciudad; fechas de hecho muy antiguas (1906); hechos en municipios fuera de la Ciudad de México. |

Valores nulos por columna en `staging.carpetas` (808,871 filas):

| Columna | Nulos | Columna | Nulos |
| --- | --- | --- | --- |
| `ao_hechos`, `mes_hechos`, `fechahecho`, `horahecho` | 198 cada una | `unidad_investigacion` | 225 |
| `ao_inicio`, `mes_inicio`, `fechainicio`, `horainicio` | 0 | `alcaldiahechos` | 8,664 |
| `delito`, `categoria_delito`, `fiscalia`, `agencia` | 0 | `municipio_hechos` | 720,110 |
| `longitud`, `latitud` | 0 (faltan como `0`) | `colonia_datos` | 33,948 |
| | | `fgj_colonia_registro` | 32,090 |

### Decisiones de limpieza

La limpieza ocurre solo en el `INSERT ... SELECT` de `sql/05_limpieza.sql`; la evidencia de cada decisión está en `sql/04_exploracion.sql` y se comprueba en `sql/06_verificacion_limpieza.sql`.

| Decisión | Filas afectadas | Razón |
| --- | --- | --- |
| `'NA'` pasa a `NULL` al cargar | | `'NA'` marca un dato ausente, no es un dato |
| Se eliminan las filas sin fecha del hecho | 198 | Sin fecha del hecho no se puede ubicar la carpeta en el tiempo |
| Se eliminan las filas con fecha del hecho posterior a la de inicio | 91 | Una carpeta no se abre antes del hecho; es un error de captura y no se sabe cuál fecha es la correcta |
| Coordenadas `0` pasan a `NULL` | 31,335 | El 0 no es una ubicación, es la marca de que no hay coordenada |
| Coordenada fuera de rango pasa a `NULL` | 1 | Latitud 9.4865, probable error de captura; no se corrige para no inventar el dato |
| Se conserva `municipio_hechos` | | En Gustavo A. Madero repite la alcaldía; es una redundancia, no un error, y se trata en la normalización |
| Se conservan los hechos fuera de CDMX | 8,664 | Son carpetas abiertas por la fiscalía de CDMX con hechos en municipios vecinos; `alcaldiahechos` queda en `NULL` |
| Se conservan los hechos anteriores a 2016 | | La carpeta se define por la fecha de inicio; denunciar tarde es plausible |

En `municipio_hechos` y `alcaldiahechos`, `NULL` significa "no aplica": una carpeta con alcaldía no tiene municipio, y una con municipio (fuera de CDMX) no tiene alcaldía.

Resultado: `limpio.carpetas` con 808,582 filas y 20 columnas (las 19 del dataset más la llave sustituta `id_carpeta`).

---

## 5. Etapa 3: normalización

El documento completo, con definiciones, teoremas, scripts y resultados, está en [`docs/Etapa3_Normalizacion.pdf`](docs/Etapa3_Normalizacion.pdf). Sigue el orden de las láminas del curso y toma las definiciones del libro *Foundations of Databases* (Abiteboul, Hull y Vianu, 1995), capítulos 8 y 11. Cada paso tiene su enunciado, su aplicación a los datos, el script, el resultado de cada consulta y una conclusión.

| Paso | Tema | Script | Resultado |
| --- | --- | --- | --- |
| 1 | Dependencias funcionales | `07_dependencias_funcionales.sql` | Se aceptan 3 de 6 candidatas; se descartan `agencia → fiscalia` (4 violaciones), `unidad_investigacion → agencia` (38) y `colonia_datos → alcaldiahechos` (257) |
| 2 | Axiomas de Armstrong | `08_axiomas.sql` | Tres DF derivadas con FD1–FD3 que se cumplen en los datos |
| 3 | Clausura y llaves | `09_clausura_de_atributos_y_claves_candidatas.sql` | La única llave candidata es `{id_carpeta}` |
| 4 | Formas normales | `10_1nf_2nf_3nf_anomalias.sql` | `limpio.carpetas` está en 2NF, no en 3NF ni BCNF; presenta las tres anomalías |
| 5 | Descomposición sin pérdida | `11_descomposicion.sql` | Cuatro tablas en BCNF; la unión natural reconstruye las 808,582 filas, sin sobrantes ni faltantes |
| 6 | Multivaluadas y 4NF | `12_multivaluadas.sql` | Cinco candidatas refutadas con el teorema de Fagin; las cuatro tablas están en 4NF |
| 7 | Esquema final | `13_esquema_final.sql` | Esquema `normalizado` con llaves primarias y foráneas, y la vista `carpetas_completas` |

### Dependencias funcionales

Las define el negocio; los datos solo pueden refutarlas. Se aceptaron tres y se descartaron tres porque los datos las violan:

```
Aceptadas:
delito       → categoria_delito
FechaInicio  → ao_inicio, mes_inicio
FechaHecho   → ao_hechos, mes_hechos

Descartadas (con el número de violaciones en los datos):
agencia → fiscalia                  4
unidad_investigacion → agencia      38
colonia_datos → alcaldiahechos      257
```

### Dependencias multivaluadas

Se probaron cinco candidatas con el teorema de Fagin (una MVD `X ↠ Y` se cumple si la relación es la unión natural de sus proyecciones sobre `XY` y `XZ`); las cinco se refutan con los datos, así que no hay MVD no triviales y las cuatro tablas finales están en 4NF. El detalle de cada candidata está en el paso 6 del PDF.

### Esquema final

![Esquema normalizado](docs/esquema_normalizado.png)

```
delitos        (delito PK, categoria_delito)
fechas_inicio  (fechainicio PK, ao_inicio, mes_inicio)
fechas_hecho   (fechahecho PK, ao_hechos, mes_hechos)
carpetas_base  (id_carpeta PK, fechahecho FK, horahecho, fechainicio FK, horainicio,
                delito FK, fiscalia, agencia, unidad_investigacion, alcaldiahechos,
                municipio_hechos, colonia_datos, fgj_colonia_registro, longitud, latitud)
```

La vista `normalizado.carpetas_completas` une las cuatro tablas y devuelve las mismas columnas y en el mismo orden que `limpio.carpetas`; se usa para escribir las consultas de la Etapa 4 sin repetir los joins.

Lo que se gana: la categoría de `VIOLENCIA FAMILIAR` pasa de estar escrita en 69,503 filas a estar en una sola fila de `delitos`. Con eso desaparecen las anomalías de actualización, inserción y borrado.

`fiscalia`, `agencia`, `unidad_investigacion` y `colonia_datos` se quedan en `carpetas_base`: sus DF candidatas tuvieron violaciones en los datos, así que no forman una jerarquía limpia.

---

## 6. Etapa 4: análisis de resultados

El documento completo, con el enunciado, la consulta, el resultado y la conclusión de cada pregunta, está en [`docs/Etapa4_Analisis.pdf`](docs/Etapa4_Analisis.pdf). Todas las consultas están en `sql/14_analisis.sql`.

**Columnas nuevas.** La vista `normalizado.carpetas_analisis` toma `carpetas_completas` y agrega cuatro columnas calculadas con las columnas naturales; no guarda datos nuevos:

| Columna nueva | Se calcula con | Qué dice |
| --- | --- | --- |
| `rezago_dias` | `fechainicio` y `fechahecho` | Días entre el hecho y la apertura de la carpeta |
| `dia_semana` | `fechahecho` | Día de la semana en que ocurrió el hecho |
| `turno` | `horahecho` | Madrugada (0 a 5 h), mañana (6 a 11), tarde (12 a 17) o noche (18 a 23) |
| `periodo_hecho` | `fechahecho` | Primer día del mes en que ocurrió el hecho |

**Criterios.** Los análisis temporales se hacen por cuándo **ocurrió** el hecho, excepto el rezago de la pregunta 8. El año 2019 solo cubre enero a junio, así que el último mes (15,770 hechos en junio) está incompleto. No hay datos de población, así que todo son conteos y proporciones, no tasas por habitante. "Delito grave" es un conjunto de 25 delitos (contra la vida, contra la libertad, integridad sexual, integridad física y robo con violencia) definido en el PDF.

### Resultados clave

| # | Pregunta | Técnica SQL | Hallazgo |
| --- | --- | --- | --- |
| 1 | Carpetas por categoría y año | `SUM() OVER` | "Delito de bajo impacto" reúne 633,728 carpetas (78.4 %); las categorías más grandes crecen de 2016 a 2018 |
| 2 | Los 10 delitos más comunes | `RANK`, suma acumulada | 10 delitos reúnen el 50.06 % de las carpetas; el primero es violencia familiar (69,503; 8.6 %) |
| 3 | Evolución mensual | `LAG`, promedio móvil | Los hechos mensuales suben de 15,072 (enero de 2016) a 22,509 (octubre de 2018); octubre es el mes más alto y febrero y enero los más bajos |
| 4 | Turno y día de la semana | `COUNT FILTER` | La tarde concentra 38.4 % y la madrugada 9.6 %; el viernes es el día más alto (15.7 %) y el domingo el más bajo (11.7 %) |
| 5 | Delito principal por turno | `ROW_NUMBER PARTITION BY` | Violencia familiar está entre los dos primeros lugares en los cuatro turnos; ningún delito pasa de 10.9 % de su turno |
| 6 | Alcaldías por volumen y delito principal | `RANK`, `ROW_NUMBER` | Cuauhtémoc, Iztapalapa y Gustavo A. Madero suman 41.4 % de las carpetas con alcaldía; el delito principal es violencia familiar en 12 de 16 alcaldías |
| 7 | Delitos graves por alcaldía y año | CTE, `LAG`, `ROW_NUMBER` | Iztapalapa tiene más graves en número (11,383) y Tláhuac la mayor proporción en 2018 (11.8 %); el grave más frecuente es robo a transeúnte en vía pública con violencia en 15 de 16 alcaldías |
| 8 | Rezago entre el hecho y la apertura, por delito | `PERCENTILE_CONT`, `HAVING` | Mediana de 1 día y promedio de 55.5; 38 % se abre el mismo día; tardan más uso indebido de atribuciones (mediana 268.5 días), insolvencia alimentaria y tortura |
| 9 | Carga y rezago por fiscalía | `RANK`, agregaciones | El rezago está en fiscalías pequeñas: delitos financieros (0.5 % de las carpetas) tiene mediana de 347 días y 90.1 % con más de 30 días |
| 10 | Concentración por colonia | suma acumulada | 241 colonias (12 %) acumulan la mitad de las carpetas y 664 (33 %) el 80 %; Centro VIII es la primera (1.4 %) |
| 11 | Delitos que más crecen y bajan | `LAG`, `RANK` | Narcomenudeo por posesión simple sube 507 % y los robos con violencia a transeúnte, pasajeros y vehículos entre 145 % y 254 % |

Los 10 delitos más comunes (pregunta 2):

| Lugar | Delito | Carpetas | % del total |
| --- | --- | --- | --- |
| 1 | VIOLENCIA FAMILIAR | 69,503 | 8.60 |
| 2 | ROBO DE OBJETOS | 52,206 | 6.46 |
| 3 | ROBO A NEGOCIO SIN VIOLENCIA | 51,418 | 6.36 |
| 4 | FRAUDE | 45,341 | 5.61 |
| 5 | DENUNCIA DE HECHOS | 44,407 | 5.49 |
| 6 | AMENAZAS | 37,413 | 4.63 |
| 7 | ROBO A TRANSEUNTE EN VIA PUBLICA CON VIOLENCIA | 29,247 | 3.62 |
| 8 | ROBO A TRANSEUNTE DE CELULAR CON VIOLENCIA | 25,957 | 3.21 |
| 9 | ROBO DE ACCESORIOS DE AUTO | 25,445 | 3.15 |
| 10 | ROBO DE OBJETOS DEL INTERIOR DE UN VEHICULO | 23,860 | 2.95 |

Carpetas por turno y por día en que ocurrió el hecho (pregunta 4):

| Turno | Carpetas | % | | Día | Carpetas | % |
| --- | --- | --- | --- | --- | --- | --- |
| Tarde | 310,375 | 38.39 | | Viernes | 126,619 | 15.66 |
| Noche | 215,337 | 26.63 | | Miércoles | 121,394 | 15.01 |
| Mañana | 205,083 | 25.36 | | Lunes | 120,876 | 14.95 |
| Madrugada | 77,787 | 9.62 | | Martes | 120,178 | 14.86 |
| | | | | Jueves | 119,956 | 14.84 |
| | | | | Sábado | 105,327 | 13.03 |
| | | | | Domingo | 94,232 | 11.65 |

**Conclusión general.** Las carpetas se concentran en el tiempo (la tarde y el viernes), en pocas alcaldías (tres suman cuatro de cada diez) y en pocos tipos de delito (diez delitos reúnen la mitad), y casi la mitad del volumen es "bajo impacto". El volumen mensual sube de 2016 a 2018, y ese aumento viene en dos terceras partes de los 10 delitos que más crecen, entre ellos narcomenudeo y los robos con violencia. Entre los delitos graves, Iztapalapa tiene el mayor número y Tláhuac la mayor proporción. El rezago de la fiscalía es corto en la mayoría de las carpetas (mediana de 1 día) pero se concentra en fiscalías pequeñas y especializadas. El conteo mide carpetas abiertas: un aumento puede reflejar más hechos, más denuncias o cambios en cómo se registran, y los datos no permiten distinguirlo.

---

## 7. Etapa 5: API REST con FastAPI

La API hace operaciones CRUD (crear, leer, actualizar y borrar) sobre las tablas del esquema `normalizado`. Está en `api/main.py`.

| Ruta | Tabla | Llave | Operaciones |
| --- | --- | --- | --- |
| `/delitos` | `normalizado.delitos` | `delito` | GET (lista y uno), POST, PUT, DELETE |
| `/fechas-hecho` | `normalizado.fechas_hecho` | `fechahecho` | GET (lista y uno), POST, DELETE |
| `/fechas-inicio` | `normalizado.fechas_inicio` | `fechainicio` | GET (lista y uno), POST, DELETE |
| `/carpetas` | `normalizado.carpetas_base` | `id_carpeta` | GET (lista y uno), POST, PUT, PATCH, DELETE |

El año y el mes de las tablas de fechas se calculan a partir de la fecha (dependencia funcional `fecha → año, mes`), por eso no se capturan ni se editan: no hay PUT en esas dos tablas.

### 1. Configurar el entorno de Python

Con la base de datos cargada y las Etapas 2 y 3 ejecutadas (existe el esquema `normalizado`). Desde la carpeta del repositorio, en PowerShell:

```powershell
cd api
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Si PowerShell bloquea la activación: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`.

### 2. Conexión a la base de datos

Por defecto se conecta a `localhost:5432`, base `proyecto_fgj`, usuario `postgres`. Cada valor se cambia con una variable de entorno, y la contraseña también se pasa así (no se guarda en el código):

```powershell
$env:DB_PASSWORD = "tu_contraseña"
# opcionales, si cambian los valores por defecto:
$env:DB_HOST = "localhost"
$env:DB_PORT = "5432"
$env:DB_NAME = "proyecto_fgj"
$env:DB_USER = "postgres"
```

Ejemplo con la configuración usada para este proyecto (base `proyectobasesdedatos` en el puerto 5423):

```powershell
$env:DB_NAME = "proyectobasesdedatos"
$env:DB_PORT = "5423"
$env:DB_PASSWORD = "tu_contraseña"
```

### 3. Ejecutar el servicio

```powershell
uvicorn main:app
```

La API queda en `http://127.0.0.1:8000`. La documentación interactiva, donde se puede probar cada ruta desde el navegador, está en `http://127.0.0.1:8000/docs`. Para detenerla, Ctrl+C.

### 4. Consumir la API

Lo más fácil es usar `http://127.0.0.1:8000/docs`: cada ruta tiene un botón **Try it out**. También se puede usar `curl.exe` desde PowerShell (se escribe `curl.exe` porque `curl` es un alias de otro comando):

```powershell
# Estado y conteo de filas de cada tabla
curl.exe http://127.0.0.1:8000/

# Leer: 5 carpetas de Coyoacán desde 2018
curl.exe "http://127.0.0.1:8000/carpetas?alcaldia=COYOACAN&hecho_desde=2018-01-01&limit=5"

# Leer una carpeta y buscar delitos
curl.exe http://127.0.0.1:8000/carpetas/1
curl.exe "http://127.0.0.1:8000/delitos?buscar=HOMICIDIO"

# Crear un delito y una carpeta (el id se asigna solo)
curl.exe -X POST http://127.0.0.1:8000/delitos -H "Content-Type: application/json" -d '{\"delito\": \"DELITO DE PRUEBA\", \"categoria_delito\": \"DELITO DE BAJO IMPACTO\"}'
curl.exe -X POST http://127.0.0.1:8000/carpetas -H "Content-Type: application/json" -d '{\"fechahecho\": \"2019-01-02\", \"horahecho\": \"10:00:00\", \"fechainicio\": \"2019-01-03\", \"horainicio\": \"09:30:00\", \"delito\": \"DELITO DE PRUEBA\", \"alcaldiahechos\": \"COYOACAN\"}'

# Actualizar: PATCH cambia solo lo que se envía; PUT reemplaza todas las columnas
curl.exe -X PATCH http://127.0.0.1:8000/carpetas/808583 -H "Content-Type: application/json" -d '{\"fiscalia\": \"PRUEBA\"}'

# Borrar
curl.exe -X DELETE http://127.0.0.1:8000/carpetas/808583
curl.exe -X DELETE "http://127.0.0.1:8000/delitos/DELITO%20DE%20PRUEBA"
```

### Reglas que aplica la API

- Una carpeta necesita un `delito` que ya exista; si no, responde 422. Sus fechas, si faltan, se crean solas en `fechas_hecho` y `fechas_inicio`.
- No se puede borrar un delito ni una fecha que todavía tenga carpetas: responde 409 por la llave foránea.
- Crear algo que ya existe responde 409; buscar algo que no existe, 404.
- `longitud` debe estar entre -180 y 180 y `latitud` entre -90 y 90.
- Las listas devuelven como máximo 1,000 filas (`limit` y `offset` para paginar).

---

## 8. Consideraciones éticas

- Los datos son abiertos y los publica el propio gobierno de la Ciudad de México. No traen nombres ni datos personales de víctimas, denunciantes o imputados.
- No se intenta identificar a ninguna persona ni cruzar la información con otras fuentes para hacerlo.
- Las coordenadas inválidas se anularon y no se imputaron, para no inventar ubicaciones.
- Las carpetas de investigación son denuncias y no sentencias: que un delito aparezca en el dataset no implica que se haya comprobado.
- **Sesgo.** El dataset solo contiene hechos que se denunciaron y se registraron. Los delitos que no se denuncian no aparecen, y la propensión a denunciar cambia según el delito y la zona, así que una alcaldía con más carpetas no es necesariamente más insegura. Además, no hay población, por lo que no se calculan tasas por habitante.
- **Lugar.** Las coordenadas y las colonias permiten ubicar zonas con más carpetas. Los resultados se presentan agregados por alcaldía o colonia y no deben usarse para señalar a personas ni a vecindarios.
- **Cambios en el registro.** Un aumento de carpetas entre años puede deberse a más hechos, más denuncias o cambios en la forma de registrar; los datos no permiten distinguirlo.
