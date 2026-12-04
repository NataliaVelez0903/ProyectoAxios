PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
VALUES (
    'morfologia-2',
    'Clasificacion verbal y formas irregulares del espanol.',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'morfologia-1')
);

CREATE TEMP TABLE contexto_morfologia (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_morfologia
VALUES (
    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'morfologia-1'),

    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'morfologia-2')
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

-- Clasificacion de los verbos y sus raices base.
WITH verbos (grupo, infinitivo, raiz) AS (
    VALUES
        ('regular', 'escuchar', 'escuch'),
        ('regular', 'esperar', 'esper'),
        ('regular', 'hablar', 'habl'),
        ('regular', 'llegar', 'lleg'),
        ('regular', 'visitar', 'visit'),

        ('explicita', 'enviar', 'envi'),
        ('explicita', 'estar', 'est'),
        ('explicita', 'querer', 'quer'),
        ('explicita', 'ser', 's'),
        ('explicita', 'venir', 'ven'),
        ('explicita', 'ver', 'v'),
        ('explicita', 'ir', 'ir')
)

INSERT INTO reglas (
    version_id, idioma, clave, valor,
    fuente_id, estado, fundamento
)
SELECT
    c.destino,
    'es',
    'morfologia.lexema.' || v.grupo || '.' || v.infinitivo,
    v.raiz,
    NULL,
    'documentada',
    'Clasificacion verbal y raiz base del infinitivo.'
FROM verbos v
CROSS JOIN contexto_morfologia c;


-- Conjugaciones explicitas.
WITH formas (
    verbo, tiempo,
    primera_singular,
    segunda_singular,
    tercera_singular,
    primera_plural,
    segunda_plural,
    tercera_plural
) AS (
    VALUES

    -- ENVIAR
    ('enviar', 'presente',
     'envío', 'envías', 'envía',
     'enviamos', 'enviáis', 'envían'),

    ('enviar', 'preterito',
     'envié', 'enviaste', 'envió',
     'enviamos', 'enviasteis', 'enviaron'),

    ('enviar', 'imperfecto',
     'enviaba', 'enviabas', 'enviaba',
     'enviábamos', 'enviabais', 'enviaban'),

    ('enviar', 'futuro',
     'enviaré', 'enviarás', 'enviará',
     'enviaremos', 'enviaréis', 'enviarán'),

    -- ESTAR
    ('estar', 'presente',
     'estoy', 'estás', 'está',
     'estamos', 'estáis', 'están'),

    ('estar', 'preterito',
     'estuve', 'estuviste', 'estuvo',
     'estuvimos', 'estuvisteis', 'estuvieron'),

    ('estar', 'imperfecto',
     'estaba', 'estabas', 'estaba',
     'estábamos', 'estabais', 'estaban'),

    ('estar', 'futuro',
     'estaré', 'estarás', 'estará',
     'estaremos', 'estaréis', 'estarán'),

    -- QUERER
    ('querer', 'presente',
     'quiero', 'quieres', 'quiere',
     'queremos', 'queréis', 'quieren'),

    ('querer', 'preterito',
     'quise', 'quisiste', 'quiso',
     'quisimos', 'quisisteis', 'quisieron'),

    ('querer', 'imperfecto',
     'quería', 'querías', 'quería',
     'queríamos', 'queríais', 'querían'),

    ('querer', 'futuro',
     'querré', 'querrás', 'querrá',
     'querremos', 'querréis', 'querrán'),

    -- SER
    ('ser', 'presente',
     'soy', 'eres', 'es',
     'somos', 'sois', 'son'),

    ('ser', 'preterito',
     'fui', 'fuiste', 'fue',
     'fuimos', 'fuisteis', 'fueron'),

    ('ser', 'imperfecto',
     'era', 'eras', 'era',
     'éramos', 'erais', 'eran'),

    ('ser', 'futuro',
     'seré', 'serás', 'será',
     'seremos', 'seréis', 'serán'),

    -- VENIR
    ('venir', 'presente',
     'vengo', 'vienes', 'viene',
     'venimos', 'venís', 'vienen'),

    ('venir', 'preterito',
     'vine', 'viniste', 'vino',
     'vinimos', 'vinisteis', 'vinieron'),

    ('venir', 'imperfecto',
     'venía', 'venías', 'venía',
     'veníamos', 'veníais', 'venían'),

    ('venir', 'futuro',
     'vendré', 'vendrás', 'vendrá',
     'vendremos', 'vendréis', 'vendrán'),

    -- VER
    ('ver', 'presente',
     'veo', 'ves', 've',
     'vemos', 'veis', 'ven'),

    ('ver', 'preterito',
     'vi', 'viste', 'vio',
     'vimos', 'visteis', 'vieron'),

    ('ver', 'imperfecto',
     'veía', 'veías', 'veía',
     'veíamos', 'veíais', 'veían'),

    ('ver', 'futuro',
     'veré', 'verás', 'verá',
     'veremos', 'veréis', 'verán'),

    -- IR
    ('ir', 'presente',
     'voy', 'vas', 'va',
     'vamos', 'vais', 'van'),

    ('ir', 'preterito',
     'fui', 'fuiste', 'fue',
     'fuimos', 'fuisteis', 'fueron'),

    ('ir', 'imperfecto',
     'iba', 'ibas', 'iba',
     'íbamos', 'ibais', 'iban'),

    ('ir', 'futuro',
     'iré', 'irás', 'irá',
     'iremos', 'iréis', 'irán')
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
    version_id, idioma, clave, valor,
    fuente_id, estado, fundamento
)
SELECT
    c.destino,
    'es',

    'morfologia.irregular.' ||
    f.verbo || '.' ||
    f.tiempo || '.' ||
    p.persona || '.' ||
    p.numero,

    CASE p.orden
        WHEN 1 THEN f.primera_singular
        WHEN 2 THEN f.segunda_singular
        WHEN 3 THEN f.tercera_singular
        WHEN 4 THEN f.primera_plural
        WHEN 5 THEN f.segunda_plural
        WHEN 6 THEN f.tercera_plural
    END,

    NULL,
    'documentada',
    'Forma verbal almacenada explicitamente.'

FROM formas f
CROSS JOIN personas p
CROSS JOIN contexto_morfologia c;

DROP TABLE contexto_morfologia;

COMMIT;