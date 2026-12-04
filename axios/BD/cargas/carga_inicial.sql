PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Primera versión del conocimiento de nuestro sistema.
-- Su número es independiente de la versión 0.7 del manual.
INSERT INTO versiones_conocimiento (nombre, descripcion)
VALUES (
    'inicial-1',
    'Carga inicial del manual 0.7 y las 15 señales del expediente.'
);

-- Conservamos el manual como fuente original.
INSERT INTO fuentes (
    tipo,
    referencia,
    contenido_original
)
VALUES (
    'manual',
    'Expediente Axios, manual 0.7, apartado 3 completo',
    CAST(readfile('fuentes/manual_0_7.txt') AS TEXT)
);

-- Conservamos las señales tal como aparecen en el expediente.
INSERT INTO fuentes (
    tipo,
    referencia,
    contenido_original,
    dia,
    voz,
    salida_decodificador
)
VALUES
(
    'senal', 'Registro inicial, señal 01',
    'anir ombraesh salok',
    1, 'Kethari',
    'Nosotros enviamos mensajes.'
),
(
    'senal', 'Registro inicial, señal 02',
    'ʔoka dra zi ʔenka vesh',
    1, 'Ozh',
    'Antes enviamos un mensaje. [zi]'
),
(
    'senal', 'Registro inicial, señal 03',
    'anul parn thal',
    2, 'Kethari',
    'Nosotros queremos paz.'
),
(
    'senal', 'Registro inicial, señal 04',
    'lom tho oruvi ilu',
    2, 'Ozh',
    'Ellos quieren paz. [tho]'
),
(
    'senal', 'Registro inicial, señal 05',
    'ra-sel kumesh vinok',
    3, 'Kethari',
    'Quince naves llegaron.'
),
(
    'senal', 'Registro inicial, señal 06',
    'venu sur tho ois-ulo gor',
    3, 'Ozh',
    'Llegarán quince naves. [tho]'
),
(
    'senal', 'Registro inicial, señal 07',
    'anir ulesh nukorok',
    4, 'Kethari',
    'Nosotros no los vimos a ustedes.'
),
(
    'senal', 'Registro inicial, señal 08',
    'ne ʔim zi ʔenka gor',
    4, 'Ozh',
    'No vimos ninguna nave. [zi]'
),
(
    'senal', 'Registro inicial, señal 09',
    'kom ulesh vinime ka',
    5, 'Kethari',
    '¿Cuándo vendrán ustedes?'
),
(
    'senal', 'Registro inicial, señal 10',
    'ʔasur mar shavi wem',
    5, 'Ozh',
    '¿Cuándo vienen ustedes? [mar]'
),
(
    'senal', 'Registro inicial, señal 11',
    'sem ombra salok ka',
    6, 'Kethari',
    '¿Quién envió el mensaje?'
),
(
    'senal', 'Registro inicial, señal 12',
    'ne tal mar shavi',
    6, 'Ozh',
    'Ustedes no hablan. [mar]'
),
(
    'senal', 'Registro inicial, señal 13',
    '(sin transcripción)',
    6, 'Desconocida',
    'Ya los escuchamos.'
),
(
    'senal', 'Registro inicial, señal 14',
    'anul ti-vo lunesh tepime',
    7, 'Kethari',
    'Nosotros esperaremos seis ciclos.'
),
(
    'senal', 'Registro inicial, señal 15',
    'bo mar ʔen sab drüm',
    7, 'Ozh',
    'Yo espero seis ciclos. [mar]'
);

COMMIT;