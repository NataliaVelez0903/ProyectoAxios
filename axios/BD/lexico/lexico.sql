PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

CREATE TABLE IF NOT EXISTS conceptos (
    id INTEGER PRIMARY KEY,
    clave TEXT NOT NULL UNIQUE,
    descripcion TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS entradas_lexicas (
    id INTEGER PRIMARY KEY,
    concepto_id INTEGER NOT NULL,
    version_id INTEGER NOT NULL,
    fuente_id INTEGER NOT NULL,

    idioma TEXT NOT NULL
        CHECK (idioma IN ('es', 'kethari', 'ozh')),

    forma TEXT NOT NULL CHECK (length(trim(forma)) > 0),

    FOREIGN KEY (concepto_id) REFERENCES conceptos(id),
    FOREIGN KEY (version_id) REFERENCES versiones_conocimiento(id),
    FOREIGN KEY (fuente_id) REFERENCES fuentes(id),

    UNIQUE (version_id, concepto_id, idioma, forma)
);

COMMIT;