-- Activa la comprobación de las relaciones entre tablas.
PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Documentos o registros que respaldan el conocimiento.
CREATE TABLE IF NOT EXISTS fuentes (
    id INTEGER PRIMARY KEY,
    tipo TEXT NOT NULL
        CHECK (tipo IN ('manual', 'senal')),
    referencia TEXT NOT NULL,
    contenido_original TEXT NOT NULL,
    registrada_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Cada fila representa una versión del conocimiento del sistema.
CREATE TABLE IF NOT EXISTS versiones_conocimiento (
    id INTEGER PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE,
    descripcion TEXT NOT NULL,
    creada_en TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMIT;