-- Migracion de esquema desde inicial-1 ... morfologia-3.
-- Ejecutar una sola vez sobre una COPIA de la base antigua.
.bail on
PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;
ALTER TABLE versiones_conocimiento
ADD COLUMN version_padre_id INTEGER REFERENCES versiones_conocimiento(id);

-- Restaurar la genealogia documentada en los scripts de cada version.
WITH padres(hijo, padre) AS (
  VALUES ('normalizacion-1','inicial-1'),
         ('numeros-1','normalizacion-1'),
         ('morfologia-1','numeros-1'),
         ('morfologia-2','morfologia-1'),
         ('morfologia-3','morfologia-2')
)
UPDATE versiones_conocimiento
SET version_padre_id = (
  SELECT p.id FROM padres r
  JOIN versiones_conocimiento p ON p.nombre = r.padre
  WHERE r.hijo = versiones_conocimiento.nombre
)
WHERE nombre IN (SELECT hijo FROM padres);

CREATE TABLE IF NOT EXISTS correcciones_lexicas (
    id INTEGER PRIMARY KEY,
    version_id INTEGER NOT NULL REFERENCES versiones_conocimiento(id),
    version_anterior_id INTEGER REFERENCES versiones_conocimiento(id),
    fuente_id INTEGER REFERENCES fuentes(id),
    idioma TEXT NOT NULL CHECK (idioma IN ('es', 'kethari', 'ozh')),
    forma TEXT NOT NULL CHECK (length(trim(forma)) > 0),
    concepto_anterior_id INTEGER REFERENCES conceptos(id),
    significado_anterior TEXT NOT NULL,
    concepto_nuevo_id INTEGER NOT NULL REFERENCES conceptos(id),
    significado_nuevo TEXT NOT NULL,
    registrada_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_preguntas_fecha
ON preguntas(recibida_en);

CREATE INDEX IF NOT EXISTS idx_correcciones_pregunta
ON correcciones(pregunta_id);

CREATE INDEX IF NOT EXISTS idx_lexico_busqueda
ON entradas_lexicas(version_id, idioma, forma);

CREATE INDEX IF NOT EXISTS idx_versiones_fecha
ON versiones_conocimiento(creada_en, id);

CREATE INDEX IF NOT EXISTS idx_lexico_forma_version
ON entradas_lexicas(forma, version_id);

CREATE INDEX IF NOT EXISTS idx_lexico_concepto_version
ON entradas_lexicas(concepto_id, version_id, idioma);

CREATE INDEX IF NOT EXISTS idx_fuentes_tipo_dia
ON fuentes(tipo, dia);

CREATE INDEX IF NOT EXISTS idx_correcciones_lexicas_forma
ON correcciones_lexicas(idioma, forma, registrada_en);

-- Vigencia temporal de cada versión del conocimiento.
CREATE VIEW IF NOT EXISTS vista_versiones_vigencia AS
SELECT
    v.id AS version_id,
    v.nombre,
    v.descripcion,
    v.version_padre_id,
    v.creada_en AS vigente_desde,
    (
        SELECT v_sig.creada_en
        FROM versiones_conocimiento AS v_sig
        WHERE v_sig.id = (
            SELECT MIN(v2.id)
            FROM versiones_conocimiento AS v2
            WHERE v2.id > v.id
        )
    ) AS vigente_hasta
FROM versiones_conocimiento AS v;

-- Vista histórica del léxico por versión y vigencia temporal.
CREATE VIEW IF NOT EXISTS vista_lexico_historico AS
SELECT
    vv.version_id,
    vv.nombre AS version_nombre,
    vv.vigente_desde,
    vv.vigente_hasta,
    c.id AS concepto_id,
    c.clave AS concepto,
    c.descripcion AS concepto_descripcion,
    e.id AS entrada_id,
    e.idioma,
    e.forma,
    e.estado,
    e.notas,
    f.tipo AS fuente_tipo,
    f.referencia AS fuente_referencia
FROM entradas_lexicas AS e
JOIN vista_versiones_vigencia AS vv ON vv.version_id = e.version_id
JOIN conceptos AS c ON c.id = e.concepto_id
JOIN fuentes AS f ON f.id = e.fuente_id;

COMMIT;
