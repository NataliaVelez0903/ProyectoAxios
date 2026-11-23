PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

INSERT INTO conceptos (clave, descripcion)
VALUES
    ('estrella', 'Estrella'),
    ('tierra',   'Tierra; el manual relaciona teka con suelo y lugares'),
    ('mensaje', 'Mensaje'),
    ('paz',     'Paz'),
    ('ciclo',   'Ciclo'),
    ('anio',    'Año'),
    ('luz',     'Luz'),
    ('criatura','Criatura o ser vivo'),
    ('hogar',   'Hogar');

-- Cada fila reúne las formas de un concepto en las tres lenguas.
WITH vocabulario (concepto, espanol, kethari, ozh) AS (
    VALUES
        ('estrella', 'estrella', 'sorin',  'ral'),
        ('tierra',   'tierra',   'teka',   'mak'),
        ('mensaje',  'mensaje',  'ombra',  'vesh'),
        ('paz',      'paz',      'parn',   'ilu'),
        ('ciclo',    'ciclo',    'lun',    'drüm'),
        ('anio',     'año',      'sorlun', 'drümak'),
        ('luz',      'luz',      'zett',   'osk'),
        ('criatura', 'criatura', 'yorr',   'fen'),
        ('hogar',    'hogar',    'hosk',   'beth')
),

-- Convertimos cada fila anterior en entradas individuales.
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

    SELECT 'criatura', 'es', 'ser vivo'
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
    formas.forma
FROM formas;

COMMIT;