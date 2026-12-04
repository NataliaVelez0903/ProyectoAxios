PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

INSERT INTO conceptos (clave, descripcion)
VALUES
    ('venir',     'Venir o llegar'),
    ('enviar',    'Enviar'),
    ('ver',       'Ver'),
    ('querer',    'Querer'),
    ('ser_estar', 'Ser o estar'),
    ('hablar',    'Hablar'),
    ('escuchar',  'Escuchar'),
    ('esperar',   'Esperar'),
    ('visitar',   'Visitar');

WITH vocabulario (concepto, espanol, kethari, ozh) AS (
    VALUES
        ('venir',     'venir',    'vin',  'sur'),
        ('enviar',    'enviar',   'sal',  'dra'),
        ('ver',       'ver',      'kor',  'ʔim'),
        ('querer',    'querer',   'thal', 'lom'),
        ('ser_estar', 'ser',      'mi',   'ha'),
        ('hablar',    'hablar',   'lar',  'tal'),
        ('escuchar',  'escuchar', 'rhu',  'nem'),
        ('esperar',   'esperar',  'tep',  'bo'),
        ('visitar',   'visitar',  'dun',  'kesh')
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

    SELECT 'venir', 'es', 'llegar'

    UNION ALL

    SELECT 'ser_estar', 'es', 'estar'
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