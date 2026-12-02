"""
API REST (FastAPI) para operaciones CRUD sobre las tablas del esquema `normalizado`.

Tablas expuestas:
  /delitos         -> normalizado.delitos        (llave: delito)
  /fechas-hecho    -> normalizado.fechas_hecho   (llave: fechahecho)
  /fechas-inicio   -> normalizado.fechas_inicio  (llave: fechainicio)
  /carpetas        -> normalizado.carpetas_base  (llave: id_carpeta)

Ejecutar:  uvicorn main:app
Documentación interactiva:  http://127.0.0.1:8000/docs
"""
import os
from datetime import date, time
from typing import Optional

import psycopg2
import psycopg2.errors
import psycopg2.extras
from fastapi import Depends, FastAPI, HTTPException, Query
from pydantic import BaseModel, Field

# ----------------------------------------------------------------------------
# Configuración (se puede cambiar aquí o con variables de entorno)
# ----------------------------------------------------------------------------
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME", "proyecto_fgj")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")
SCHEMA = "normalizado"
MAX_LIMIT = 1000  # máximo de filas por consulta

MESES = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio",
         "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]

app = FastAPI(
    title="API de carpetas de investigación (FGJ CDMX)",
    description="CRUD sobre las tablas normalizadas del proyecto final de Bases de Datos.",
    version="1.0.0",
)


# ----------------------------------------------------------------------------
# Conexión a la base de datos (una por petición)
# ----------------------------------------------------------------------------
def get_db():
    try:
        conn = psycopg2.connect(
            host=DB_HOST, port=DB_PORT, dbname=DB_NAME,
            user=DB_USER, password=DB_PASSWORD,
            options=f"-c search_path={SCHEMA}",
        )
    except psycopg2.OperationalError as e:
        raise HTTPException(503, f"No se pudo conectar a la base de datos: {e}")
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def run(conn, sql, params=(), one=False, fetch=True):
    """Ejecuta una consulta y regresa filas como diccionarios."""
    with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
        try:
            cur.execute(sql, params)
        except psycopg2.errors.ForeignKeyViolation as e:
            conn.rollback()
            raise HTTPException(409, f"Violación de llave foránea: {e.diag.message_detail or e}")
        except psycopg2.errors.UniqueViolation:
            conn.rollback()
            raise HTTPException(409, "Ya existe un registro con esa llave.")
        except psycopg2.errors.CheckViolation as e:
            conn.rollback()
            raise HTTPException(422, f"Dato fuera de las reglas de la tabla: {e.diag.message_primary}")
        if not fetch:
            return cur.rowcount
        rows = cur.fetchall()
        return (rows[0] if rows else None) if one else rows


def no_encontrado(nombre, llave):
    return HTTPException(404, f"{nombre} '{llave}' no existe.")


# ----------------------------------------------------------------------------
# Modelos
# ----------------------------------------------------------------------------
class DelitoIn(BaseModel):
    categoria_delito: str = Field(min_length=1)


class DelitoCrear(DelitoIn):
    delito: str = Field(min_length=1)


class FechaCrear(BaseModel):
    fecha: date


class CarpetaIn(BaseModel):
    fechahecho: date
    horahecho: time
    fechainicio: date
    horainicio: time
    delito: str
    fiscalia: Optional[str] = None
    agencia: Optional[str] = None
    unidad_investigacion: Optional[str] = None
    alcaldiahechos: Optional[str] = None
    municipio_hechos: Optional[str] = None
    colonia_datos: Optional[str] = None
    fgj_colonia_registro: Optional[str] = None
    longitud: Optional[float] = Field(default=None, ge=-180, le=180)
    latitud: Optional[float] = Field(default=None, ge=-90, le=90)


class CarpetaParcial(BaseModel):
    """Para PATCH: solo se envían las columnas que se quieren cambiar."""
    fechahecho: Optional[date] = None
    horahecho: Optional[time] = None
    fechainicio: Optional[date] = None
    horainicio: Optional[time] = None
    delito: Optional[str] = None
    fiscalia: Optional[str] = None
    agencia: Optional[str] = None
    unidad_investigacion: Optional[str] = None
    alcaldiahechos: Optional[str] = None
    municipio_hechos: Optional[str] = None
    colonia_datos: Optional[str] = None
    fgj_colonia_registro: Optional[str] = None
    longitud: Optional[float] = Field(default=None, ge=-180, le=180)
    latitud: Optional[float] = Field(default=None, ge=-90, le=90)


# ----------------------------------------------------------------------------
# Raíz
# ----------------------------------------------------------------------------
@app.get("/", tags=["General"])
def raiz(db=Depends(get_db)):
    """Comprueba que la API y la base de datos responden y muestra los conteos."""
    return {
        "api": "carpetas de investigación FGJ CDMX",
        "docs": "/docs",
        "filas": {
            t: run(db, f"SELECT count(*) AS n FROM {t}", one=True)["n"]
            for t in ("delitos", "fechas_hecho", "fechas_inicio", "carpetas_base")
        },
    }


# ----------------------------------------------------------------------------
# DELITOS
# ----------------------------------------------------------------------------
@app.get("/delitos", tags=["Delitos"])
def listar_delitos(categoria: Optional[str] = None,
                   buscar: Optional[str] = Query(None, description="Texto contenido en el nombre"),
                   limit: int = Query(100, ge=1, le=MAX_LIMIT), offset: int = Query(0, ge=0),
                   db=Depends(get_db)):
    sql, p = "SELECT * FROM delitos WHERE true", []
    if categoria:
        sql += " AND categoria_delito = %s"; p.append(categoria)
    if buscar:
        sql += " AND delito ILIKE %s"; p.append(f"%{buscar}%")
    sql += " ORDER BY delito LIMIT %s OFFSET %s"
    return run(db, sql, p + [limit, offset])


@app.get("/delitos/{delito}", tags=["Delitos"])
def obtener_delito(delito: str, db=Depends(get_db)):
    fila = run(db, "SELECT * FROM delitos WHERE delito = %s", (delito,), one=True)
    if not fila:
        raise no_encontrado("Delito", delito)
    return fila


@app.post("/delitos", status_code=201, tags=["Delitos"])
def crear_delito(d: DelitoCrear, db=Depends(get_db)):
    return run(db, "INSERT INTO delitos (delito, categoria_delito) VALUES (%s, %s) RETURNING *",
               (d.delito, d.categoria_delito), one=True)


@app.put("/delitos/{delito}", tags=["Delitos"])
def actualizar_delito(delito: str, d: DelitoIn, db=Depends(get_db)):
    fila = run(db, "UPDATE delitos SET categoria_delito = %s WHERE delito = %s RETURNING *",
               (d.categoria_delito, delito), one=True)
    if not fila:
        raise no_encontrado("Delito", delito)
    return fila


@app.delete("/delitos/{delito}", tags=["Delitos"])
def borrar_delito(delito: str, db=Depends(get_db)):
    """Falla con 409 si todavía hay carpetas con ese delito."""
    fila = run(db, "DELETE FROM delitos WHERE delito = %s RETURNING *", (delito,), one=True)
    if not fila:
        raise no_encontrado("Delito", delito)
    return {"borrado": fila}


# ----------------------------------------------------------------------------
# FECHAS (hecho e inicio). Año y mes se calculan a partir de la fecha
# (dependencia funcional fecha -> año, mes), por eso no se capturan ni se editan.
# ----------------------------------------------------------------------------
def montar_fechas(ruta, tabla, col_fecha, col_anio, col_mes, etiqueta):
    @app.get(f"/{ruta}", tags=[etiqueta], name=f"listar_{tabla}")
    def listar(desde: Optional[date] = None, hasta: Optional[date] = None,
               limit: int = Query(100, ge=1, le=MAX_LIMIT), offset: int = Query(0, ge=0),
               db=Depends(get_db)):
        sql, p = f"SELECT * FROM {tabla} WHERE true", []
        if desde:
            sql += f" AND {col_fecha} >= %s"; p.append(desde)
        if hasta:
            sql += f" AND {col_fecha} <= %s"; p.append(hasta)
        sql += f" ORDER BY {col_fecha} LIMIT %s OFFSET %s"
        return run(db, sql, p + [limit, offset])

    @app.get(f"/{ruta}/{{fecha}}", tags=[etiqueta], name=f"obtener_{tabla}")
    def obtener(fecha: date, db=Depends(get_db)):
        fila = run(db, f"SELECT * FROM {tabla} WHERE {col_fecha} = %s", (fecha,), one=True)
        if not fila:
            raise no_encontrado("Fecha", fecha)
        return fila

    @app.post(f"/{ruta}", status_code=201, tags=[etiqueta], name=f"crear_{tabla}")
    def crear(f: FechaCrear, db=Depends(get_db)):
        return run(db, f"INSERT INTO {tabla} ({col_fecha}, {col_anio}, {col_mes}) "
                       f"VALUES (%s, %s, %s) RETURNING *",
                   (f.fecha, f.fecha.year, MESES[f.fecha.month - 1]), one=True)

    @app.delete(f"/{ruta}/{{fecha}}", tags=[etiqueta], name=f"borrar_{tabla}")
    def borrar(fecha: date, db=Depends(get_db)):
        """Falla con 409 si todavía hay carpetas con esa fecha."""
        fila = run(db, f"DELETE FROM {tabla} WHERE {col_fecha} = %s RETURNING *", (fecha,), one=True)
        if not fila:
            raise no_encontrado("Fecha", fecha)
        return {"borrado": fila}


montar_fechas("fechas-hecho", "fechas_hecho", "fechahecho", "ao_hechos", "mes_hechos", "Fechas del hecho")
montar_fechas("fechas-inicio", "fechas_inicio", "fechainicio", "ao_inicio", "mes_inicio", "Fechas de inicio")


# ----------------------------------------------------------------------------
# CARPETAS
# ----------------------------------------------------------------------------
COLS = ["fechahecho", "horahecho", "fechainicio", "horainicio", "delito", "fiscalia", "agencia",
        "unidad_investigacion", "alcaldiahechos", "municipio_hechos", "colonia_datos",
        "fgj_colonia_registro", "longitud", "latitud"]


def asegurar_fechas(db, fechahecho, fechainicio):
    """Si las fechas no existen en sus tablas, las crea (año y mes se derivan)."""
    for tabla, col, anio, mes, f in (
        ("fechas_hecho", "fechahecho", "ao_hechos", "mes_hechos", fechahecho),
        ("fechas_inicio", "fechainicio", "ao_inicio", "mes_inicio", fechainicio),
    ):
        if f is not None:
            run(db, f"INSERT INTO {tabla} ({col}, {anio}, {mes}) VALUES (%s, %s, %s) "
                    f"ON CONFLICT ({col}) DO NOTHING",
                (f, f.year, MESES[f.month - 1]), fetch=False)


def validar_delito(db, delito):
    if delito is not None and not run(db, "SELECT 1 AS x FROM delitos WHERE delito = %s", (delito,), one=True):
        raise HTTPException(422, f"El delito '{delito}' no existe; créalo primero con POST /delitos.")


@app.get("/carpetas", tags=["Carpetas"])
def listar_carpetas(delito: Optional[str] = None, alcaldia: Optional[str] = None,
                    fiscalia: Optional[str] = None,
                    hecho_desde: Optional[date] = None, hecho_hasta: Optional[date] = None,
                    limit: int = Query(50, ge=1, le=MAX_LIMIT), offset: int = Query(0, ge=0),
                    db=Depends(get_db)):
    sql, p = "SELECT * FROM carpetas_base WHERE true", []
    for cond, val in ((" AND delito = %s", delito), (" AND alcaldiahechos = %s", alcaldia),
                      (" AND fiscalia = %s", fiscalia), (" AND fechahecho >= %s", hecho_desde),
                      (" AND fechahecho <= %s", hecho_hasta)):
        if val:
            sql += cond; p.append(val)
    sql += " ORDER BY id_carpeta LIMIT %s OFFSET %s"
    return run(db, sql, p + [limit, offset])


@app.get("/carpetas/{id_carpeta}", tags=["Carpetas"])
def obtener_carpeta(id_carpeta: int, db=Depends(get_db)):
    fila = run(db, "SELECT * FROM carpetas_base WHERE id_carpeta = %s", (id_carpeta,), one=True)
    if not fila:
        raise no_encontrado("Carpeta", id_carpeta)
    return fila


@app.post("/carpetas", status_code=201, tags=["Carpetas"])
def crear_carpeta(c: CarpetaIn, db=Depends(get_db)):
    """El id se asigna solo (máximo + 1). El delito debe existir; las fechas se crean si faltan."""
    validar_delito(db, c.delito)
    asegurar_fechas(db, c.fechahecho, c.fechainicio)
    run(db, "LOCK TABLE carpetas_base IN SHARE ROW EXCLUSIVE MODE", fetch=False)
    cols = ", ".join(COLS)
    marcas = ", ".join(["%s"] * len(COLS))
    return run(db, f"INSERT INTO carpetas_base (id_carpeta, {cols}) "
                   f"VALUES ((SELECT COALESCE(MAX(id_carpeta), 0) + 1 FROM carpetas_base), {marcas}) RETURNING *",
               [getattr(c, k) for k in COLS], one=True)


@app.put("/carpetas/{id_carpeta}", tags=["Carpetas"])
def reemplazar_carpeta(id_carpeta: int, c: CarpetaIn, db=Depends(get_db)):
    """Reemplaza todas las columnas de la carpeta."""
    validar_delito(db, c.delito)
    asegurar_fechas(db, c.fechahecho, c.fechainicio)
    sets = ", ".join(f"{k} = %s" for k in COLS)
    fila = run(db, f"UPDATE carpetas_base SET {sets} WHERE id_carpeta = %s RETURNING *",
               [getattr(c, k) for k in COLS] + [id_carpeta], one=True)
    if not fila:
        raise no_encontrado("Carpeta", id_carpeta)
    return fila


@app.patch("/carpetas/{id_carpeta}", tags=["Carpetas"])
def modificar_carpeta(id_carpeta: int, c: CarpetaParcial, db=Depends(get_db)):
    """Cambia solo las columnas enviadas."""
    cambios = c.model_dump(exclude_unset=True)
    if not cambios:
        raise HTTPException(422, "No se envió ninguna columna para modificar.")
    validar_delito(db, cambios.get("delito"))
    asegurar_fechas(db, cambios.get("fechahecho"), cambios.get("fechainicio"))
    sets = ", ".join(f"{k} = %s" for k in cambios)
    fila = run(db, f"UPDATE carpetas_base SET {sets} WHERE id_carpeta = %s RETURNING *",
               list(cambios.values()) + [id_carpeta], one=True)
    if not fila:
        raise no_encontrado("Carpeta", id_carpeta)
    return fila


@app.delete("/carpetas/{id_carpeta}", tags=["Carpetas"])
def borrar_carpeta(id_carpeta: int, db=Depends(get_db)):
    fila = run(db, "DELETE FROM carpetas_base WHERE id_carpeta = %s RETURNING *", (id_carpeta,), one=True)
    if not fila:
        raise no_encontrado("Carpeta", id_carpeta)
    return {"borrado": fila}
