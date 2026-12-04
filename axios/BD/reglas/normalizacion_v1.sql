PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
VALUES (
    'normalizacion-1',
    'Conserva tildes en el analisis; agrega signos y claves de busqueda.',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'inicial-1')
);

-- Identificadores utilizados únicamente durante esta migración.
CREATE TEMP TABLE contexto_normalizacion (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_normalizacion
VALUES (
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'inicial-1'),
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'normalizacion-1')
);

-- Copiamos el léxico.
INSERT INTO entradas_lexicas (
    concepto_id, version_id, fuente_id, idioma, forma, estado, notas
)
SELECT
    e.concepto_id, c.destino, e.fuente_id,
    e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_normalizacion c ON e.version_id = c.origen;

-- Asociamos las categorías a las nuevas entradas.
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

-- Copiamos los sistemas de numeración.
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

-- Copiamos las reglas anteriores.
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    c.destino, r.idioma, r.clave, r.valor,
    r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_normalizacion c ON r.version_id = c.origen;

-- Conservamos las fuentes disponibles.
INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_normalizacion c ON vf.version_id = c.origen;

-- Añadimos la configuración nueva.
WITH nuevas (clave, valor) AS (
    VALUES
        ('normalizacion.busqueda.á', 'a'),
        ('normalizacion.busqueda.é', 'e'),
        ('normalizacion.busqueda.í', 'i'),
        ('normalizacion.busqueda.ó', 'o'),
        ('normalizacion.busqueda.ú', 'u'),
        ('normalizacion.busqueda.ü', 'u'),

        ('normalizacion.signo.¿', '¿'),
        ('normalizacion.signo.?', '?'),
        ('normalizacion.signo.¡', '¡'),
        ('normalizacion.signo.!', '!')
)
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    c.destino,
    'es',
    n.clave,
    n.valor,
    NULL,
    'documentada',
    'Decision de normalizacion: separar signos y crear una clave '
    || 'de busqueda sin acentos; conservar tildes y enye en el texto.'
FROM nuevas n
CROSS JOIN contexto_normalizacion c;

DROP TABLE contexto_normalizacion;
COMMIT;