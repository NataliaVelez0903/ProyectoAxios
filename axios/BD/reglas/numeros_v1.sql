PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
VALUES (
    'numeros-1',
    'Vocabulario numerico del espanol y rango de cero a 9999.',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'normalizacion-1')
);

CREATE TEMP TABLE contexto_normalizacion (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_normalizacion
VALUES (
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'normalizacion-1'),
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'numeros-1')
);

-- Copiar el léxico.
INSERT INTO entradas_lexicas (
    concepto_id, version_id, fuente_id, idioma, forma, estado, notas
)
SELECT
    e.concepto_id, c.destino, e.fuente_id,
    e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_normalizacion c ON e.version_id = c.origen;

-- Copiar las categorías.
INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT nueva.id, ec.categoria_id
FROM entradas_categorias ec
JOIN entradas_lexicas anterior ON anterior.id = ec.entrada_id
JOIN contexto_normalizacion c ON anterior.version_id = c.origen
JOIN entradas_lexicas nueva
  ON nueva.version_id = c.destino
 AND nueva.concepto_id = anterior.concepto_id
 AND nueva.idioma = anterior.idioma
 AND nueva.forma = anterior.forma;

-- Copiar los sistemas de numeración.
INSERT INTO sistemas_numeracion (
    idioma, version_id, base, separador, fundamento, fuente_id
)
SELECT
    s.idioma, c.destino, s.base,
    s.separador, s.fundamento, s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_normalizacion c ON s.version_id = c.origen;

INSERT INTO digitos (sistema_id, valor, forma, fuente_id)
SELECT nuevo.id, d.valor, d.forma, d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior ON anterior.id = d.sistema_id
JOIN contexto_normalizacion c ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
  ON nuevo.version_id = c.destino
 AND nuevo.idioma = anterior.idioma;

-- Copiar las reglas.
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    c.destino, r.idioma, r.clave, r.valor,
    r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_normalizacion c ON r.version_id = c.origen;

-- Copiar las referencias a fuentes.
INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_normalizacion c ON vf.version_id = c.origen;

-- Configuración del vocabulario numérico español.
WITH nuevas (grupo, palabra, valor) AS (
    VALUES
        ('cero', 'cero', '0'),

        ('unidad', 'uno', '1'),
        ('unidad_ambigua', 'un', '1'),
        ('unidad_ambigua', 'una', '1'),
        ('unidad', 'dos', '2'),
        ('unidad', 'tres', '3'),
        ('unidad', 'cuatro', '4'),
        ('unidad', 'cinco', '5'),
        ('unidad', 'seis', '6'),
        ('unidad', 'siete', '7'),
        ('unidad', 'ocho', '8'),
        ('unidad', 'nueve', '9'),

        ('simple', 'diez', '10'),
        ('simple', 'once', '11'),
        ('simple', 'doce', '12'),
        ('simple', 'trece', '13'),
        ('simple', 'catorce', '14'),
        ('simple', 'quince', '15'),
        ('simple', 'dieciséis', '16'),
        ('simple', 'diecisiete', '17'),
        ('simple', 'dieciocho', '18'),
        ('simple', 'diecinueve', '19'),
        ('simple', 'veinte', '20'),
        ('simple', 'veintiuno', '21'),
        ('simple', 'veintidós', '22'),
        ('simple', 'veintitrés', '23'),
        ('simple', 'veinticuatro', '24'),
        ('simple', 'veinticinco', '25'),
        ('simple', 'veintiséis', '26'),
        ('simple', 'veintisiete', '27'),
        ('simple', 'veintiocho', '28'),
        ('simple', 'veintinueve', '29'),
        ('simple', 'veintiún', '21'),
        ('simple', 'veintiuna', '21'),

        ('decena', 'treinta', '30'),
        ('decena', 'cuarenta', '40'),
        ('decena', 'cincuenta', '50'),
        ('decena', 'sesenta', '60'),
        ('decena', 'setenta', '70'),
        ('decena', 'ochenta', '80'),
        ('decena', 'noventa', '90'),

        ('centena_exacta', 'cien', '100'),
        ('centena', 'ciento', '100'),
        ('centena', 'doscientos', '200'),
        ('centena', 'trescientos', '300'),
        ('centena', 'cuatrocientos', '400'),
        ('centena', 'quinientos', '500'),
        ('centena', 'seiscientos', '600'),
        ('centena', 'setecientos', '700'),
        ('centena', 'ochocientos', '800'),
        ('centena', 'novecientos', '900'),

        ('centena', 'doscientas', '200'),
        ('centena', 'trescientas', '300'),
        ('centena', 'cuatrocientas', '400'),
        ('centena', 'quinientas', '500'),
        ('centena', 'seiscientas', '600'),
        ('centena', 'setecientas', '700'),
        ('centena', 'ochocientas', '800'),
        ('centena', 'novecientas', '900'),

        ('millar', 'mil', '1000'),
        ('conector', 'y', ''),

        ('limite', 'minimo', '0'),
        ('limite', 'maximo', '9999')
)
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    c.destino,
    'es',
    'numero.' || n.grupo || '.' || n.palabra,
    n.valor,
    NULL,
    'documentada',
    'Vocabulario numerico del espanol. Un y una requieren contexto; '
    || 'los limites se aplican al valor completo.'
FROM nuevas n
CROSS JOIN contexto_normalizacion c;

DROP TABLE contexto_normalizacion;
COMMIT;