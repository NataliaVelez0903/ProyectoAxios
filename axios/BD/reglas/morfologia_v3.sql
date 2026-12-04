PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Crear una nueva version del conocimiento.
INSERT INTO versiones_conocimiento (
    nombre,
    descripcion,
    version_padre_id
)
VALUES (
    'morfologia-3',
    'Reglas para reconocer perifrases verbales del espanol.',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'morfologia-2')
);

-- Identificar la version anterior y la nueva.
CREATE TEMP TABLE contexto_morfologia (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_morfologia
VALUES (
    (
        SELECT id
        FROM versiones_conocimiento
        WHERE nombre = 'morfologia-2'
    ),
    (
        SELECT id
        FROM versiones_conocimiento
        WHERE nombre = 'morfologia-3'
    )
);

-- Copiar las entradas lexicas.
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
    e.concepto_id,
    c.destino,
    e.fuente_id,
    e.idioma,
    e.forma,
    e.estado,
    e.notas
FROM entradas_lexicas e
JOIN contexto_morfologia c
    ON e.version_id = c.origen;


-- Copiar las categorias gramaticales.
INSERT INTO entradas_categorias (
    entrada_id,
    categoria_id
)
SELECT
    nueva.id,
    ec.categoria_id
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
    idioma,
    version_id,
    base,
    separador,
    fundamento,
    fuente_id
)
SELECT
    s.idioma,
    c.destino,
    s.base,
    s.separador,
    s.fundamento,
    s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_morfologia c
    ON s.version_id = c.origen;


-- Copiar los digitos.
INSERT INTO digitos (
    sistema_id,
    valor,
    forma,
    fuente_id
)
SELECT
    nuevo.id,
    d.valor,
    d.forma,
    d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior
    ON anterior.id = d.sistema_id
JOIN contexto_morfologia c
    ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
    ON nuevo.version_id = c.destino
    AND nuevo.idioma = anterior.idioma;


-- Copiar todas las reglas anteriores.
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
    r.idioma,
    r.clave,
    r.valor,
    r.fuente_id,
    r.estado,
    r.fundamento
FROM reglas r
JOIN contexto_morfologia c
    ON r.version_id = c.origen;


-- Copiar las fuentes de conocimiento.
INSERT INTO versiones_fuentes (
    version_id,
    fuente_id
)
SELECT
    c.destino,
    vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_morfologia c
    ON vf.version_id = c.origen;


-- Reglas para la construccion ir + a + infinitivo.
WITH datos (clave, valor) AS (
    VALUES
        (
            'morfologia.perifrasis.ir_a_infinitivo.auxiliar',
            'ir'
        ),

        (
            'morfologia.perifrasis.ir_a_infinitivo.enlace',
            'a'
        ),

        (
            'morfologia.perifrasis.ir_a_infinitivo.tiempo.presente',
            'futuro_perifrastico'
        ),

        (
            'morfologia.perifrasis.ir_a_infinitivo.tiempo.imperfecto',
            'prospectivo_pasado'
        )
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
    d.clave,
    d.valor,
    NULL,
    'documentada',
    'Posible construccion de ir seguido de a e infinitivo.'
FROM datos d
CROSS JOIN contexto_morfologia c;


-- Eliminar la tabla temporal.
DROP TABLE contexto_morfologia;

-- Confirmar los cambios.
COMMIT;