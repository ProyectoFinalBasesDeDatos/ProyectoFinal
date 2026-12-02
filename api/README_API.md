## Etapa 5. API REST con FastAPI

La API hace operaciones CRUD (crear, leer, actualizar y borrar) sobre las tablas del esquema `normalizado`. Está en `api/main.py`.

| Ruta | Tabla | Llave | Operaciones |
|---|---|---|---|
| `/delitos` | `normalizado.delitos` | `delito` | GET (lista y uno), POST, PUT, DELETE |
| `/fechas-hecho` | `normalizado.fechas_hecho` | `fechahecho` | GET (lista y uno), POST, DELETE |
| `/fechas-inicio` | `normalizado.fechas_inicio` | `fechainicio` | GET (lista y uno), POST, DELETE |
| `/carpetas` | `normalizado.carpetas_base` | `id_carpeta` | GET (lista y uno), POST, PUT, PATCH, DELETE |

El año y el mes de las tablas de fechas se calculan a partir de la fecha (dependencia funcional `fecha → año, mes`), por eso no se capturan ni se editan: no hay PUT en esas dos tablas.

### 1. Configurar el entorno de Python

Con la base `proyecto_fgj` cargada y las Etapas 2 y 3 ejecutadas (existe el esquema `normalizado`). Desde la carpeta del repositorio, en PowerShell:

```powershell
cd api
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Si PowerShell bloquea la activación: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`.

### 2. Conexión a la base

Por defecto se conecta a `localhost:5432`, base `proyecto_fgj`, usuario `postgres`. La contraseña se pasa con una variable de entorno (no se guarda en el código):

```powershell
$env:DB_PASSWORD = "tu_contraseña"
# opcionales, si cambian los valores por defecto:
# $env:DB_HOST = "localhost"; $env:DB_PORT = "5432"; $env:DB_NAME = "proyecto_fgj"; $env:DB_USER = "postgres"
```

### 3. Ejecutar el servicio

```powershell
uvicorn main:app --reload
```

La API queda en `http://127.0.0.1:8000`. La documentación interactiva, donde se puede probar cada ruta desde el navegador, está en `http://127.0.0.1:8000/docs`.

### 4. Consumir la API

```powershell
# Estado y conteo de filas de cada tabla
curl.exe http://127.0.0.1:8000/

# Leer: 5 carpetas de Coyoacán desde 2018
curl.exe "http://127.0.0.1:8000/carpetas?alcaldia=COYOACAN&hecho_desde=2018-01-01&limit=5"

# Leer una carpeta y un delito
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

(En PowerShell se usa `curl.exe` porque `curl` es un alias de otro comando; también se puede probar todo desde `/docs`.)

### Reglas que aplica la API

- Una carpeta necesita un `delito` que ya exista; si no, responde 422. Sus fechas, si faltan, se crean solas en `fechas_hecho` y `fechas_inicio`.
- No se puede borrar un delito ni una fecha que todavía tenga carpetas: responde 409 por la llave foránea.
- Crear algo que ya existe responde 409; buscar algo que no existe, 404.
- `longitud` debe estar entre -180 y 180 y `latitud` entre -90 y 90.
- Las listas devuelven como máximo 1,000 filas (`limit` y `offset` para paginar).
