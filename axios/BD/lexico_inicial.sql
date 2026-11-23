PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

INSERT INTO conceptos (clave, descripcion)
VALUES
    ('planeta', 'Mundo o planeta entero'),
    ('agua', 'Agua'),
    ('nave', 'Nave');

-- Lista temporal de las palabras que vamos a incorporar.
WITH vocabulario (concepto, idioma, forma) AS (
    VALUES
        ('planeta', 'es',      'planeta'),
        ('planeta', 'es',      'mundo'),
        ('planeta', 'kethari', 'vael'),
        ('planeta', 'ozh',     'thüm'),

        ('agua',    'es',      'agua'),
        ('agua',    'kethari', 'dahl'),
        ('agua',    'ozh',     'naʔ'),

        ('nave',    'es',      'nave'),
        ('nave',    'kethari', 'kum'),
        ('nave',    'ozh',     'gor')
)
INSERT INTO entradas_lexicas (
    concepto_id,
    version_id,
    fuente_id,
    idioma,
    forma
)
SELECT
    (
        SELECT id
        FROM conceptos
        WHERE clave = vocabulario.concepto
    ),
    (
        SELECT id
        FROM versiones_conocimiento
        WHERE nombre = 'inicial-1'
    ),
    (
        SELECT id
        FROM fuentes
        WHERE tipo = 'manual'
          AND referencia =
              'Expediente Axios, manual 0.7, apartado 3 completo'
    ),
    vocabulario.idioma,
    vocabulario.forma
FROM vocabulario;

COMMIT;