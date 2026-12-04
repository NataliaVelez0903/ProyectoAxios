PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

CREATE TABLE reglas (
    id INTEGER PRIMARY KEY,
    version_id INTEGER NOT NULL REFERENCES versiones_conocimiento(id),
    idioma TEXT NOT NULL CHECK (idioma IN ('es', 'kethari', 'ozh')),
    clave TEXT NOT NULL,
    valor TEXT NOT NULL,
    fuente_id INTEGER REFERENCES fuentes(id),
    estado TEXT NOT NULL DEFAULT 'documentada'
        CHECK (estado IN ('documentada', 'pendiente')),
    fundamento TEXT NOT NULL,
    UNIQUE (version_id, idioma, clave)
);

WITH datos (idioma, clave, valor, estado) AS (
    VALUES
    ('kethari', 'orden', 'sujeto,objeto,verbo', 'documentada'),
    ('kethari', 'sujeto.obligatorio', '1', 'documentada'),
    ('kethari', 'articulos', '0', 'documentada'),
    ('kethari', 'tiempo.presente.sufijo', '', 'documentada'),
    ('kethari', 'tiempo.pasado.sufijo', 'ok', 'documentada'),
    ('kethari', 'tiempo.futuro.sufijo', 'ime', 'documentada'),
    ('kethari', 'negacion.prefijo', 'nu', 'documentada'),
    ('kethari', 'plural.sufijo', 'esh', 'documentada'),
    ('kethari', 'plural.con_numero', '1', 'documentada'),
    ('kethari', 'numero.posicion', 'antes_sustantivo', 'documentada'),
    ('kethari', 'pregunta.final', 'ka', 'documentada'),
    ('kethari', 'interrogativo.posicion', 'inicio', 'documentada'),
    ('kethari', 'poseedor.posicion', 'antes_poseido', 'documentada'),

    ('ozh', 'orden', 'verbo,evidencial,sujeto,objeto', 'documentada'),
    ('ozh', 'sujeto.obligatorio', '1', 'documentada'),
    ('ozh', 'articulos', '0', 'documentada'),
    ('ozh', 'verbo.varia_tiempo', '0', 'documentada'),
    ('ozh', 'tiempo.presente.marcador', '', 'documentada'),
    ('ozh', 'tiempo.pasado.marcador', 'ʔoka', 'documentada'),
    ('ozh', 'tiempo.futuro.marcador', 'venu', 'documentada'),
    ('ozh', 'tiempo.marcador.posicion', 'inicio', 'documentada'),
    ('ozh', 'negacion.palabra', 'ne', 'documentada'),
    ('ozh', 'negacion.posicion', 'antes_verbo', 'documentada'),
    ('ozh', 'plural.sufijo', '', 'documentada'),
    ('ozh', 'pregunta.prefijo', 'ʔa', 'documentada'),
    ('ozh', 'interrogativo.posicion', 'final', 'documentada'),
    ('ozh', 'poseedor.posicion', 'despues_poseido', 'documentada'),
    ('ozh', 'evidencial.obligatorio', '1', 'documentada'),
    ('ozh', 'evidencial.directo', 'zi', 'documentada'),
    ('ozh', 'evidencial.reportado', 'mar', 'documentada'),
    ('ozh', 'evidencial.inferido', 'tho', 'documentada'),
    ('ozh', 'pregunta.evidencial.referente', 'sin_resolver', 'pendiente')
)
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    (
        SELECT id FROM versiones_conocimiento
        WHERE nombre = 'inicial-1'
    ),
    idioma,
    clave,
    valor,
    (
        SELECT id FROM fuentes
        WHERE referencia =
            'Expediente Axios, manual 0.7, apartado 3 completo'
    ),
    estado,
    'Manual 0.7, apartados 3.3 a 3.5. Afijos almacenados sin guion de notacion.'
FROM datos;

-- Fuentes disponibles en cada versión del conocimiento.
CREATE TABLE versiones_fuentes (
    version_id INTEGER NOT NULL REFERENCES versiones_conocimiento(id),
    fuente_id INTEGER NOT NULL REFERENCES fuentes(id),
    PRIMARY KEY (version_id, fuente_id)
);

INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT v.id, f.id
FROM versiones_conocimiento AS v
CROSS JOIN fuentes AS f
WHERE v.nombre = 'inicial-1';

-- Intentos de incorporar archivos nuevos, incluidos los fallidos.
CREATE TABLE cargas (
    id INTEGER PRIMARY KEY,
    archivo TEXT NOT NULL,
    contenido_original TEXT NOT NULL,
    recibida_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado TEXT NOT NULL DEFAULT 'pendiente'
        CHECK (estado IN ('pendiente', 'aplicada', 'rechazada', 'error')),
    version_id INTEGER REFERENCES versiones_conocimiento(id),
    detalle TEXT NOT NULL DEFAULT '',
    CHECK (estado <> 'aplicada' OR version_id IS NOT NULL)
);

-- Se registra la entrada antes de comenzar a procesarla.
CREATE TABLE preguntas (
    id INTEGER PRIMARY KEY,
    recibida_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version_id INTEGER NOT NULL REFERENCES versiones_conocimiento(id),
    texto_original TEXT NOT NULL,
    texto_normalizado TEXT,
    texto_corregido TEXT,
    representacion_intermedia TEXT,
    estado TEXT NOT NULL DEFAULT 'pendiente'
        CHECK (estado IN ('pendiente', 'completada', 'retenida', 'error')),
    detalle TEXT NOT NULL DEFAULT ''
);

CREATE TABLE correcciones (
    id INTEGER PRIMARY KEY,
    pregunta_id INTEGER NOT NULL REFERENCES preguntas(id),
    inicio INTEGER NOT NULL CHECK (inicio >= 0),
    fin INTEGER NOT NULL CHECK (fin > inicio),
    original TEXT NOT NULL,
    reemplazo TEXT NOT NULL,
    distancia INTEGER NOT NULL CHECK (distancia >= 0)
);

CREATE TABLE traducciones (
    id INTEGER PRIMARY KEY,
    pregunta_id INTEGER NOT NULL REFERENCES preguntas(id),
    idioma TEXT NOT NULL CHECK (idioma IN ('kethari', 'ozh')),
    texto TEXT,
    estado TEXT NOT NULL DEFAULT 'pendiente'
        CHECK (
            estado IN ('pendiente', 'valida', 'invalida', 'retenida', 'error')
        ),
    validada_en TEXT,
    detalle TEXT NOT NULL DEFAULT '',
    UNIQUE (pregunta_id, idioma),

    CHECK (
        estado <> 'valida'
        OR (
            texto IS NOT NULL
            AND length(trim(texto)) > 0
            AND validada_en IS NOT NULL
        )
    )
);

-- Salida de cada fase para implementar el modo traza.
CREATE TABLE trazas (
    id INTEGER PRIMARY KEY,
    pregunta_id INTEGER NOT NULL REFERENCES preguntas(id),
    paso INTEGER NOT NULL CHECK (paso >= 1),
    fase TEXT NOT NULL,
    entrada TEXT,
    salida TEXT,
    estado TEXT NOT NULL CHECK (estado IN ('ok', 'error', 'retenida')),
    registrada_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (pregunta_id, paso)
);

-- Historial explícito de correcciones del léxico entre versiones.
-- Permite separar conceptos al corregir una sola lengua (ej. teka en Kethari)
-- sin alterar las otras lenguas (ej. mak en Ozh) ni perder versiones previas.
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

CREATE INDEX idx_preguntas_fecha
ON preguntas(recibida_en);

CREATE INDEX idx_correcciones_pregunta
ON correcciones(pregunta_id);

CREATE INDEX idx_lexico_busqueda
ON entradas_lexicas(version_id, idioma, forma);

CREATE INDEX idx_versiones_fecha
ON versiones_conocimiento(creada_en, id);

CREATE INDEX idx_lexico_forma_version
ON entradas_lexicas(forma, version_id);

CREATE INDEX idx_lexico_concepto_version
ON entradas_lexicas(concepto_id, version_id, idioma);

CREATE INDEX idx_fuentes_tipo_dia
ON fuentes(tipo, dia);

CREATE INDEX idx_correcciones_lexicas_forma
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

-- Cada pregunta recibe automáticamente sus dos destinos.
CREATE TRIGGER preguntas_crear_destinos
AFTER INSERT ON preguntas
BEGIN
    INSERT INTO traducciones (pregunta_id, idioma)
    VALUES (NEW.id, 'kethari'), (NEW.id, 'ozh');
END;

CREATE TRIGGER preguntas_insertar_pendientes
BEFORE INSERT ON preguntas
WHEN NEW.estado <> 'pendiente'
BEGIN
    SELECT RAISE(
        ABORT,
        'Una pregunta debe registrarse primero como pendiente'
    );
END;

-- Impide completar una pregunta sin ambos resultados válidos.
CREATE TRIGGER preguntas_completar
BEFORE UPDATE OF estado ON preguntas
WHEN NEW.estado = 'completada'
 AND (
    SELECT COUNT(*)
    FROM traducciones
    WHERE pregunta_id = NEW.id AND estado = 'valida'
 ) <> 2
BEGIN
    SELECT RAISE(ABORT, 'Faltan dos traducciones validadas');
END;

COMMIT;