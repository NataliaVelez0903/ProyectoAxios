PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

CREATE TABLE sistemas_numeracion (
    id INTEGER PRIMARY KEY,

    idioma TEXT NOT NULL
        CHECK (idioma IN ('kethari', 'ozh')),

    version_id INTEGER NOT NULL,
    base INTEGER NOT NULL CHECK (base >= 2),
    separador TEXT NOT NULL,
    fundamento TEXT NOT NULL,
    fuente_id INTEGER NOT NULL,

    FOREIGN KEY (version_id)
        REFERENCES versiones_conocimiento(id),

    FOREIGN KEY (fuente_id)
        REFERENCES fuentes(id),

    UNIQUE (version_id, idioma)
);

CREATE TABLE digitos (
    sistema_id INTEGER NOT NULL,
    valor INTEGER NOT NULL CHECK (valor >= 0),
    forma TEXT NOT NULL CHECK (length(trim(forma)) > 0),
    fuente_id INTEGER NOT NULL,

    PRIMARY KEY (sistema_id, valor),
    UNIQUE (sistema_id, forma),

    FOREIGN KEY (sistema_id)
        REFERENCES sistemas_numeracion(id),

    FOREIGN KEY (fuente_id)
        REFERENCES fuentes(id)
);

-- Registramos la interpretación de cada sistema.
WITH sistemas (idioma, base, fundamento, referencia) AS (
    VALUES
        (
            'kethari',
            6,
            'Base 6 deducida: ti-vo representa seis. '
            || 'También concuerda con ra-sel como quince.',
            'Registro inicial, señal 14'
        ),
        (
            'ozh',
            10,
            'Base 10 deducida del ejemplo del manual: '
            || 'ois-ulo representa quince.',
            'Expediente Axios, manual 0.7, apartado 3 completo'
        )
)
INSERT INTO sistemas_numeracion (
    idioma,
    version_id,
    base,
    separador,
    fundamento,
    fuente_id
)
SELECT
    sistemas.idioma,
    (
        SELECT id
        FROM versiones_conocimiento
        WHERE nombre = 'inicial-1'
    ),
    sistemas.base,
    '-',
    sistemas.fundamento,
    (
        SELECT id
        FROM fuentes
        WHERE referencia = sistemas.referencia
    )
FROM sistemas;

-- Las formas de los dígitos proceden del manual.
WITH vocabulario (idioma, valor, forma) AS (
    VALUES
        ('kethari', 0, 'vo'),
        ('kethari', 1, 'ti'),
        ('kethari', 2, 'ra'),
        ('kethari', 3, 'sel'),
        ('kethari', 4, 'mok'),
        ('kethari', 5, 'pai'),

        ('ozh', 0, 'zu'),
        ('ozh', 1, 'ois'),
        ('ozh', 2, 'dav'),
        ('ozh', 3, 'kru'),
        ('ozh', 4, 'fem'),
        ('ozh', 5, 'ulo'),
        ('ozh', 6, 'sab'),
        ('ozh', 7, 'nir'),
        ('ozh', 8, 'tok'),
        ('ozh', 9, 'hev')
)
INSERT INTO digitos (
    sistema_id,
    valor,
    forma,
    fuente_id
)
SELECT
    s.id,
    vocabulario.valor,
    vocabulario.forma,
    (
        SELECT id
        FROM fuentes
        WHERE tipo = 'manual'
          AND referencia =
              'Expediente Axios, manual 0.7, apartado 3 completo'
    )
FROM vocabulario
JOIN sistemas_numeracion AS s
    ON s.idioma = vocabulario.idioma
JOIN versiones_conocimiento AS v
    ON v.id = s.version_id
WHERE v.nombre = 'inicial-1';

COMMIT;