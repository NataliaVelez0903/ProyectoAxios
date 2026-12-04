BEGIN TRANSACTION;

ALTER TABLE fuentes
ADD COLUMN dia INTEGER CHECK (dia >= 1);

ALTER TABLE fuentes
ADD COLUMN voz TEXT
CHECK (voz IS NULL OR lower(voz) IN ('kethari', 'ozh', 'desconocida'));

ALTER TABLE fuentes
ADD COLUMN salida_decodificador TEXT;

COMMIT;