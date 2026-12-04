-- Version motor-3: politica de retrotraduccion.
-- Ejecutar una sola vez; motor-2 debe ser la ultima version de esta base.
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TEMP TABLE contexto_motor3 (
    origen INTEGER NOT NULL,
    destino INTEGER
);

INSERT INTO contexto_motor3 (origen)
VALUES (
    (SELECT id FROM versiones_conocimiento
     WHERE nombre = 'motor-2'
       AND id = (SELECT MAX(id) FROM versiones_conocimiento))
);

INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
SELECT 'motor-3', 'Politica configurable de pluralizacion, concordancia y tiempos en retrotraduccion.', origen
FROM contexto_motor3;

UPDATE contexto_motor3
SET destino = (SELECT id FROM versiones_conocimiento WHERE nombre = 'motor-3');

INSERT INTO entradas_lexicas
    (concepto_id, version_id, fuente_id, idioma, forma, estado, notas)
SELECT e.concepto_id, c.destino, e.fuente_id, e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_motor3 c ON e.version_id = c.origen;

INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT nueva.id, ec.categoria_id
FROM entradas_categorias ec
JOIN entradas_lexicas anterior ON anterior.id = ec.entrada_id
JOIN contexto_motor3 c ON anterior.version_id = c.origen
JOIN entradas_lexicas nueva
  ON nueva.version_id = c.destino
 AND nueva.concepto_id = anterior.concepto_id
 AND nueva.idioma = anterior.idioma
 AND nueva.forma = anterior.forma;

INSERT INTO sistemas_numeracion
    (idioma, version_id, base, separador, fundamento, fuente_id)
SELECT s.idioma, c.destino, s.base, s.separador, s.fundamento, s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_motor3 c ON s.version_id = c.origen;

INSERT INTO digitos (sistema_id, valor, forma, fuente_id)
SELECT nuevo.id, d.valor, d.forma, d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior ON anterior.id = d.sistema_id
JOIN contexto_motor3 c ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
  ON nuevo.version_id = c.destino AND nuevo.idioma = anterior.idioma;

INSERT INTO reglas (version_id, idioma, clave, valor, fuente_id, estado, fundamento)
SELECT c.destino, r.idioma, r.clave, r.valor, r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_motor3 c ON r.version_id = c.origen;

INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_motor3 c ON vf.version_id = c.origen;

WITH nuevas(clave, valor, fundamento) AS (
    VALUES
      ('sintaxis.retro.plural.vocales', 'aeiouáéíóúü', 'Clase de vocales para seleccionar la regla nominal.'),
      ('sintaxis.retro.plural.vocal', 'sintaxis.plural.regla.s', 'Sufijo aplicable tras vocal, segun la gramatica simplificada del proyecto.'),
      ('sintaxis.retro.plural.consonante', 'sintaxis.plural.regla.es', 'Sufijo aplicable tras consonante, salvo sustituciones especificas.'),
      ('sintaxis.retro.nominal.persona', '3', 'Los grupos nominales no pronominales concuerdan en tercera persona.'),
      ('sintaxis.retro.cantidad.singular', '1', 'Cantidad que mantiene el singular en la politica del proyecto.'),
      ('sintaxis.retro.concordancia.usted', '3|singular', 'Usted requiere tercera persona singular aunque comparte concepto con tu.'),
      ('sintaxis.retro.tiempo.pasado', 'preterito|imperfecto', 'Lecturas alternativas del pasado sin distincion de aspecto.')
)
INSERT INTO reglas (version_id, idioma, clave, valor, fuente_id, estado, fundamento)
SELECT c.destino, 'es', n.clave, n.valor, NULL, 'documentada', n.fundamento
FROM nuevas n CROSS JOIN contexto_motor3 c;

DROP TABLE contexto_motor3;
COMMIT;
