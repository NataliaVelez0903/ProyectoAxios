PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
VALUES (
    'morfologia-1',
    'Reglas de conjugacion verbal regular del espanol.',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'numeros-1')
);

CREATE TEMP TABLE contexto_morfologia (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_morfologia
VALUES (
    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'numeros-1'),

    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'morfologia-1')
);

-- Copiar las entradas lexicas.
INSERT INTO entradas_lexicas (
    concepto_id, version_id, fuente_id,
    idioma, forma, estado, notas
)
SELECT
    e.concepto_id, c.destino, e.fuente_id,
    e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_morfologia c
    ON e.version_id = c.origen;

-- Copiar las categorias gramaticales.
INSERT INTO entradas_categorias (
    entrada_id, categoria_id
)
SELECT nueva.id, ec.categoria_id
FROM entradas_categorias ec
JOIN entradas_lexicas anterior
    ON anterior.id = ec.entrada_id
JOIN contexto_morfologia c
    ON anterior.version_id = c.origen
JOIN entradas_lexicas nueva
    ON nueva.version_id = c.destino
    AND nueva.concepto_id = anterior.concepto_id
    AND nueva.idioma = anterior.idioma
    AND nueva.forma = anterior.forma;

-- Copiar los sistemas de numeracion.
INSERT INTO sistemas_numeracion (
    idioma, version_id, base,
    separador, fundamento, fuente_id
)
SELECT
    s.idioma, c.destino, s.base,
    s.separador, s.fundamento, s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_morfologia c
    ON s.version_id = c.origen;

-- Copiar los digitos.
INSERT INTO digitos (
    sistema_id, valor, forma, fuente_id
)
SELECT nuevo.id, d.valor, d.forma, d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior
    ON anterior.id = d.sistema_id
JOIN contexto_morfologia c
    ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
    ON nuevo.version_id = c.destino
    AND nuevo.idioma = anterior.idioma;

-- Copiar las reglas anteriores.
INSERT INTO reglas (
    version_id, idioma, clave, valor,
    fuente_id, estado, fundamento
)
SELECT
    c.destino, r.idioma, r.clave, r.valor,
    r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_morfologia c
    ON r.version_id = c.origen;

-- Copiar las fuentes.
INSERT INTO versiones_fuentes (
    version_id, fuente_id
)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_morfologia c
    ON vf.version_id = c.origen;

-- Terminaciones verbales regulares.
WITH terminaciones (
    grupo, tiempo,
    primera_singular,
    segunda_singular,
    tercera_singular,
    primera_plural,
    segunda_plural,
    tercera_plural
) AS (
    VALUES

    -- Presente.
    ('ar', 'presente',
     'o', 'as', 'a', 'amos', 'áis', 'an'),

    ('er', 'presente',
     'o', 'es', 'e', 'emos', 'éis', 'en'),

    ('ir', 'presente',
     'o', 'es', 'e', 'imos', 'ís', 'en'),

    -- Preterito perfecto simple.
    ('ar', 'preterito',
     'é', 'aste', 'ó', 'amos', 'asteis', 'aron'),

    ('er', 'preterito',
     'í', 'iste', 'ió', 'imos', 'isteis', 'ieron'),

    ('ir', 'preterito',
     'í', 'iste', 'ió', 'imos', 'isteis', 'ieron'),

    -- Preterito imperfecto.
    ('ar', 'imperfecto',
     'aba', 'abas', 'aba', 'ábamos', 'abais', 'aban'),

    ('er', 'imperfecto',
     'ía', 'ías', 'ía', 'íamos', 'íais', 'ían'),

    ('ir', 'imperfecto',
     'ía', 'ías', 'ía', 'íamos', 'íais', 'ían'),

    -- Futuro simple.
    ('ar', 'futuro',
     'aré', 'arás', 'ará', 'aremos', 'aréis', 'arán'),

    ('er', 'futuro',
     'eré', 'erás', 'erá', 'eremos', 'eréis', 'erán'),

    ('ir', 'futuro',
     'iré', 'irás', 'irá', 'iremos', 'iréis', 'irán')
),

personas (orden, persona, numero) AS (
    VALUES
        (1, '1', 'singular'),
        (2, '2', 'singular'),
        (3, '3', 'singular'),
        (4, '1', 'plural'),
        (5, '2', 'plural'),
        (6, '3', 'plural')
)

INSERT INTO reglas (
    version_id,
    idioma,
    clave,
    valor,
    fuente_id,
    estado,
    fundamento
)
SELECT
    c.destino,
    'es',

    'morfologia.regular.' ||
    t.grupo || '.' ||
    t.tiempo || '.' ||
    p.persona || '.' ||
    p.numero,

    CASE p.orden
        WHEN 1 THEN t.primera_singular
        WHEN 2 THEN t.segunda_singular
        WHEN 3 THEN t.tercera_singular
        WHEN 4 THEN t.primera_plural
        WHEN 5 THEN t.segunda_plural
        WHEN 6 THEN t.tercera_plural
    END,

    NULL,
    'documentada',
    'Terminaciones de conjugacion regular del modo indicativo.'

FROM terminaciones t
CROSS JOIN personas p
CROSS JOIN contexto_morfologia c;

DROP TABLE contexto_morfologia;

COMMIT;