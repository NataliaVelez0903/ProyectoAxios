PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Permite registrar distinciones y correcciones léxicas por versión.
ALTER TABLE entradas_lexicas
ADD COLUMN estado TEXT NOT NULL DEFAULT 'documentado'
CHECK (estado IN ('documentado', 'distincion_pendiente', 'corregido'));

ALTER TABLE entradas_lexicas
ADD COLUMN notas TEXT NOT NULL DEFAULT '';

INSERT INTO conceptos (clave, descripcion)
VALUES
    ('yo',             'Pronombre de primera persona singular'),
    ('tu_usted',        'Pronombre para tú o usted según el manual'),
    ('el_ella',         'Pronombre de tercera persona singular'),
    ('nosotros',        'Primera persona plural; distinción pendiente en Kethari'),
    ('ustedes',         'Pronombre para ustedes'),
    ('ellos_ellas',     'Pronombre de tercera persona plural'),
    ('pregunta_que',    'Interrogativo qué'),
    ('pregunta_cuando', 'Interrogativo cuándo'),
    ('pregunta_donde',  'Interrogativo dónde'),
    ('pregunta_cuantos','Interrogativo cuántos'),
    ('pregunta_quien',  'Interrogativo quién');

WITH vocabulario (concepto, espanol, kethari, ozh) AS (
    VALUES
        ('yo',              'yo',       'an',    'ʔen'),
        ('tu_usted',         'tú',       'ul',    'sha'),
        ('el_ella',          'él',       'ir',    'oru'),
        ('nosotros',         'nosotros', 'anul',  'ʔenka'),
        ('ustedes',          'ustedes',  'ulesh', 'shavi'),
        ('ellos_ellas',      'ellos',    'iresh', 'oruvi'),
        ('pregunta_que',     'qué',      'kel',   'wu'),
        ('pregunta_cuando',  'cuándo',   'kom',   'wem'),
        ('pregunta_donde',   'dónde',    'dor',   'wor'),
        ('pregunta_cuantos', 'cuántos',  'kai',   'wak'),
        ('pregunta_quien',   'quién',    'sem',   'wis')
),
formas (concepto, idioma, forma) AS (
    SELECT concepto, 'es', espanol
    FROM vocabulario

    UNION ALL

    SELECT concepto, 'kethari', kethari
    FROM vocabulario

    UNION ALL

    SELECT concepto, 'ozh', ozh
    FROM vocabulario

    UNION ALL

    SELECT 'tu_usted', 'es', 'usted'

    UNION ALL

    SELECT 'el_ella', 'es', 'ella'

    UNION ALL

    SELECT 'ellos_ellas', 'es', 'ellas'

    UNION ALL

    SELECT 'nosotros', 'kethari', 'anir'
)
INSERT INTO entradas_lexicas (
    concepto_id,
    version_id,
    fuente_id,
    idioma,
    forma,
    estado,
    notas
)
SELECT
    (
        SELECT id
        FROM conceptos
        WHERE clave = formas.concepto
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
    formas.idioma,
    formas.forma,

    CASE
        WHEN formas.concepto = 'nosotros'
         AND formas.idioma = 'kethari'
        THEN 'distincion_pendiente'
        ELSE 'documentado'
    END,

    CASE
        WHEN formas.concepto = 'nosotros'
         AND formas.idioma = 'kethari'
        THEN
            'El manual traduce anul y anir como nosotros, '
            || 'pero no establece la diferencia entre ambas formas.'
        ELSE ''
    END

FROM formas;

COMMIT;