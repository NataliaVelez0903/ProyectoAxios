PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

CREATE TABLE categorias_gramaticales (
    id INTEGER PRIMARY KEY,
    codigo TEXT NOT NULL UNIQUE,
    descripcion TEXT NOT NULL
);

CREATE TABLE entradas_categorias (
    entrada_id INTEGER NOT NULL,
    categoria_id INTEGER NOT NULL,

    PRIMARY KEY (entrada_id, categoria_id),

    FOREIGN KEY (entrada_id)
        REFERENCES entradas_lexicas(id) ON DELETE CASCADE,

    FOREIGN KEY (categoria_id)
        REFERENCES categorias_gramaticales(id)
);

INSERT INTO categorias_gramaticales (codigo, descripcion)
VALUES
    ('sustantivo', 'Designa entidades, sustancias o conceptos'),
    ('verbo', 'Expresa acciones o estados'),
    ('pronombre', 'Identifica participantes de la oración'),
    ('interrogativo', 'Introduce una pregunta sobre información específica');

-- Clasificación inicial de los conceptos que ya cargamos.
WITH clasificacion (concepto, categoria) AS (
    VALUES
        ('planeta',  'sustantivo'),
        ('agua',     'sustantivo'),
        ('nave',     'sustantivo'),
        ('estrella', 'sustantivo'),
        ('tierra',   'sustantivo'),
        ('mensaje',  'sustantivo'),
        ('paz',      'sustantivo'),
        ('ciclo',    'sustantivo'),
        ('anio',     'sustantivo'),
        ('luz',      'sustantivo'),
        ('criatura', 'sustantivo'),
        ('hogar',    'sustantivo'),

        ('venir',     'verbo'),
        ('enviar',    'verbo'),
        ('ver',       'verbo'),
        ('querer',    'verbo'),
        ('ser_estar', 'verbo'),
        ('hablar',    'verbo'),
        ('escuchar',  'verbo'),
        ('esperar',   'verbo'),
        ('visitar',   'verbo'),

        ('yo',         'pronombre'),
        ('tu_usted',    'pronombre'),
        ('el_ella',     'pronombre'),
        ('nosotros',    'pronombre'),
        ('ustedes',     'pronombre'),
        ('ellos_ellas', 'pronombre'),

        ('pregunta_que',     'interrogativo'),
        ('pregunta_cuando',  'interrogativo'),
        ('pregunta_donde',   'interrogativo'),
        ('pregunta_cuantos', 'interrogativo'),
        ('pregunta_quien',   'interrogativo')
)

INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT
    e.id,
    g.id
FROM clasificacion AS cl
JOIN conceptos AS c
    ON c.clave = cl.concepto
JOIN entradas_lexicas AS e
    ON e.concepto_id = c.id
JOIN categorias_gramaticales AS g
    ON g.codigo = cl.categoria
JOIN versiones_conocimiento AS v
    ON v.id = e.version_id
WHERE v.nombre = 'inicial-1';

COMMIT;