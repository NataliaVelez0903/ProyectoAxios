-- Version motor-2: configuracion del corrector ortografico.
-- Ejecutar una sola vez; motor-1 debe ser la ultima version de esta base.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TEMP TABLE contexto_motor2 (
    origen INTEGER NOT NULL,
    destino INTEGER
);

INSERT INTO contexto_motor2 (origen)
VALUES (
    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'motor-1'
       AND id = (SELECT MAX(id) FROM versiones_conocimiento))
);

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
SELECT 'motor-2', 'Politica configurable del corrector Levenshtein.', origen
FROM contexto_motor2;

UPDATE contexto_motor2
SET destino = (SELECT id FROM versiones_conocimiento WHERE nombre = 'motor-2');

INSERT INTO entradas_lexicas
    (concepto_id, version_id, fuente_id, idioma, forma, estado, notas)
SELECT e.concepto_id, c.destino, e.fuente_id, e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_motor2 c ON e.version_id = c.origen;

INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT nueva.id, ec.categoria_id
FROM entradas_categorias ec
JOIN entradas_lexicas anterior ON anterior.id = ec.entrada_id
JOIN contexto_motor2 c ON anterior.version_id = c.origen
JOIN entradas_lexicas nueva
  ON nueva.version_id = c.destino
 AND nueva.concepto_id = anterior.concepto_id
 AND nueva.idioma = anterior.idioma
 AND nueva.forma = anterior.forma;

INSERT INTO sistemas_numeracion
    (idioma, version_id, base, separador, fundamento, fuente_id)
SELECT s.idioma, c.destino, s.base, s.separador, s.fundamento, s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_motor2 c ON s.version_id = c.origen;

INSERT INTO digitos (sistema_id, valor, forma, fuente_id)
SELECT nuevo.id, d.valor, d.forma, d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior ON anterior.id = d.sistema_id
JOIN contexto_motor2 c ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
  ON nuevo.version_id = c.destino AND nuevo.idioma = anterior.idioma;

INSERT INTO reglas (version_id, idioma, clave, valor, fuente_id, estado, fundamento)
SELECT c.destino, r.idioma, r.clave, r.valor, r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_motor2 c ON r.version_id = c.origen;

INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_motor2 c ON vf.version_id = c.origen;

WITH nuevas(clave, valor, fundamento) AS (
    VALUES
      ('normalizacion.corrector.longitud_minima', '4', 'Longitud minima para sugerencias aproximadas.'),
      ('normalizacion.corrector.longitud_extendida', '8', 'Longitud a partir de la cual se aplica el umbral extendido.'),
      ('normalizacion.corrector.distancia_basica', '1', 'Distancia maxima de Levenshtein para palabras de longitud basica.'),
      ('normalizacion.corrector.distancia_extendida', '2', 'Distancia maxima de Levenshtein para palabras largas.'),
      ('sintaxis.corrector.duplicacion.automatico', '1', 'Politica del proyecto: habilitar correccion univoca por duplicacion accidental.'),
      ('sintaxis.corrector.duplicacion.distancia_maxima', '1', 'Distancia maxima para corregir automaticamente una duplicacion.')
)
INSERT INTO reglas (version_id, idioma, clave, valor, fuente_id, estado, fundamento)
SELECT c.destino, 'es', n.clave, n.valor, NULL, 'documentada', n.fundamento
FROM nuevas n CROSS JOIN contexto_motor2 c;

DROP TABLE contexto_motor2;
COMMIT;
