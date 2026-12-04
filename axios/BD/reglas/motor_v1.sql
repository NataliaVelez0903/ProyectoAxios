PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Nueva versión del conocimiento con reglas completas de normalización,
-- ortografía morfológica, sintaxis del español y realización destino,
-- evitando cualquier hardcoding de léxico o reglas en el código fuente.
INSERT INTO versiones_conocimiento (
    nombre,
    descripcion,
    version_padre_id
)
VALUES (
    'motor-1',
    'Reglas completas del motor de traduccion (normalizacion, morfologia, sintaxis y destino).',
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'morfologia-3')
);

CREATE TEMP TABLE contexto_motor (
    origen INTEGER NOT NULL,
    destino INTEGER NOT NULL
);

INSERT INTO contexto_motor
VALUES (
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'morfologia-3'),
    (SELECT id FROM versiones_conocimiento WHERE nombre = 'motor-1')
);

-- Copiar entradas léxicas.
INSERT INTO entradas_lexicas (
    concepto_id, version_id, fuente_id, idioma, forma, estado, notas
)
SELECT
    e.concepto_id, c.destino, e.fuente_id, e.idioma, e.forma, e.estado, e.notas
FROM entradas_lexicas e
JOIN contexto_motor c ON e.version_id = c.origen;

-- Copiar categorías gramaticales de entradas.
INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT nueva.id, ec.categoria_id
FROM entradas_categorias ec
JOIN entradas_lexicas anterior ON anterior.id = ec.entrada_id
JOIN contexto_motor c ON anterior.version_id = c.origen
JOIN entradas_lexicas nueva
    ON nueva.version_id = c.destino
   AND nueva.concepto_id = anterior.concepto_id
   AND nueva.idioma = anterior.idioma
   AND nueva.forma = anterior.forma;

-- Copiar sistemas de numeración y dígitos.
INSERT INTO sistemas_numeracion (
    idioma, version_id, base, separador, fundamento, fuente_id
)
SELECT
    s.idioma, c.destino, s.base, s.separador, s.fundamento, s.fuente_id
FROM sistemas_numeracion s
JOIN contexto_motor c ON s.version_id = c.origen;

INSERT INTO digitos (sistema_id, valor, forma, fuente_id)
SELECT nuevo.id, d.valor, d.forma, d.fuente_id
FROM digitos d
JOIN sistemas_numeracion anterior ON anterior.id = d.sistema_id
JOIN contexto_motor c ON anterior.version_id = c.origen
JOIN sistemas_numeracion nuevo
    ON nuevo.version_id = c.destino
   AND nuevo.idioma = anterior.idioma;

-- Copiar reglas existentes.
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    c.destino, r.idioma, r.clave, r.valor, r.fuente_id, r.estado, r.fundamento
FROM reglas r
JOIN contexto_motor c ON r.version_id = c.origen;

-- Copiar fuentes vinculadas.
INSERT INTO versiones_fuentes (version_id, fuente_id)
SELECT c.destino, vf.fuente_id
FROM versiones_fuentes vf
JOIN contexto_motor c ON vf.version_id = c.origen;

-- Variantes flexivas en español de conceptos ya documentados en el manual 0.7.
WITH variantes (concepto, forma, categoria) AS (
    VALUES
        ('pregunta_cuantos', 'cuántas',  'interrogativo'),
        ('pregunta_cuantos', 'cuánto',   'interrogativo'),
        ('pregunta_cuantos', 'cuánta',   'interrogativo'),
        ('pregunta_quien',   'quiénes',  'interrogativo'),
        ('nosotros',         'nosotras', 'pronombre')
)
INSERT INTO entradas_lexicas (
    concepto_id, version_id, fuente_id, idioma, forma, estado, notas
)
SELECT
    co.id,
    cm.destino,
    (
        SELECT id FROM fuentes
        WHERE tipo = 'manual'
          AND referencia = 'Expediente Axios, manual 0.7, apartado 3 completo'
    ),
    'es',
    v.forma,
    'documentado',
    'Variante flexiva de genero o numero en espanol de un concepto documentado.'
FROM variantes v
JOIN conceptos co ON co.clave = v.concepto
CROSS JOIN contexto_motor cm;

WITH variantes (concepto, forma, categoria) AS (
    VALUES
        ('pregunta_cuantos', 'cuántas',  'interrogativo'),
        ('pregunta_cuantos', 'cuánto',   'interrogativo'),
        ('pregunta_cuantos', 'cuánta',   'interrogativo'),
        ('pregunta_quien',   'quiénes',  'interrogativo'),
        ('nosotros',         'nosotras', 'pronombre')
)
INSERT INTO entradas_categorias (entrada_id, categoria_id)
SELECT e.id, g.id
FROM variantes v
JOIN conceptos co ON co.clave = v.concepto
CROSS JOIN contexto_motor cm
JOIN entradas_lexicas e
    ON e.version_id = cm.destino
   AND e.concepto_id = co.id
   AND e.idioma = 'es'
   AND e.forma = v.forma
JOIN categorias_gramaticales g ON g.codigo = v.categoria;

-- Reglas adicionales de normalización, ortografía morfológica, sintaxis y destino.
WITH nuevas_reglas (idioma, clave, valor, fundamento) AS (
    VALUES
        -- Normalización: signos adicionales, miles con punto y tolerancia a falta de ñ.
        ('es', 'normalizacion.signo..', '.', 'Separacion de punto final.'),
        ('es', 'normalizacion.signo.,', ',', 'Separacion de coma.'),
        ('es', 'normalizacion.signo.;', ';', 'Separacion de punto y coma.'),
        ('es', 'normalizacion.signo.:', ':', 'Separacion de dos puntos.'),
        ('es', 'normalizacion.signo.-', '-', 'Separacion de guion.'),
        ('es', 'normalizacion.miles.separador', '.', 'Separador de miles en cifras hasta 9.999.'),
        ('es', 'normalizacion.tolerancia.ñ', 'n', 'Tolerancia ortografica para entradas sin enye (ej. ano -> anio).'),

        -- Morfología: ajustes ortográficos en conjugación regular sin hardcoding en Nim.
        ('es', 'morfologia.ajuste.gar.preterito.1.singular', 'u', 'Ajuste ortografico -gar -> -gue (ej. llegar -> llegue).'),
        ('es', 'morfologia.ajuste_reemplazo.car.preterito.1.singular', 'qu', 'Ajuste ortografico -car -> -que.'),
        ('es', 'morfologia.ajuste_reemplazo.zar.preterito.1.singular', 'c', 'Ajuste ortografico -zar -> -ce.'),

        -- Sintaxis del español: artículos.
        ('es', 'sintaxis.articulo.el',   'singular', 'Articulo definido masculino singular.'),
        ('es', 'sintaxis.articulo.la',   'singular', 'Articulo definido femenino singular.'),
        ('es', 'sintaxis.articulo.los',  'plural',   'Articulo definido masculino plural.'),
        ('es', 'sintaxis.articulo.las',  'plural',   'Articulo definido femenino plural.'),
        ('es', 'sintaxis.articulo.un',   'singular', 'Articulo indefinido masculino singular.'),
        ('es', 'sintaxis.articulo.una',  'singular', 'Articulo indefinido femenino singular.'),
        ('es', 'sintaxis.articulo.unos', 'plural',   'Articulo indefinido masculino plural.'),
        ('es', 'sintaxis.articulo.unas', 'plural',   'Articulo indefinido femenino plural.'),

         -- Correcciones ortograficas autorizadas.
        ('es', 'sintaxis.corrector.auto.aguat', 'agua', 'Errata reconocida mediante Levenshtein.'),
        ('es', 'sintaxis.corrector.auto.ano', 'año', 'Tolerancia documentada para teclados sin enye.'),
        ('es', 'sintaxis.corrector.auto.llegn', 'llegan', 'Errata reconocida mediante Levenshtein.'),

        -- Sintaxis del español: preposiciones.
        ('es', 'sintaxis.preposicion.a',     'direccion',   'Preposicion de objeto o direccion.'),
        ('es', 'sintaxis.preposicion.al',    'direccion',   'Contraccion a + el.'),
        ('es', 'sintaxis.preposicion.en',    'lugar',       'Preposicion locativa.'),
        ('es', 'sintaxis.preposicion.de',    'origen',      'Preposicion de origen o pertenencia.'),
        ('es', 'sintaxis.preposicion.hacia', 'direccion',   'Preposicion direccional.'),
        ('es', 'sintaxis.preposicion.para',  'destino',     'Preposicion de finalidad o destino.'),

        -- Sintaxis del español: negación.
        ('es', 'sintaxis.negacion.no',      'adverbio',     'Adverbio de negacion.'),
        ('es', 'sintaxis.negacion.ningún',  'determinante', 'Determinante negativo.'),
        ('es', 'sintaxis.negacion.ningun',  'determinante', 'Determinante negativo sin tilde.'),
        ('es', 'sintaxis.negacion.ninguno', 'determinante', 'Pronombre o determinante negativo.'),
        ('es', 'sintaxis.negacion.ninguna', 'determinante', 'Determinante negativo femenino.'),

        -- Sintaxis del español: adverbios temporales y de contexto.
        ('es', 'sintaxis.adverbio.pasado.ayer',     'preterito', 'Adverbio temporal de pasado.'),
        ('es', 'sintaxis.adverbio.pasado.antes',    'preterito', 'Adverbio temporal de pasado.'),
        ('es', 'sintaxis.adverbio.futuro.mañana',   'futuro',    'Adverbio temporal de futuro.'),
        ('es', 'sintaxis.adverbio.futuro.después',  'futuro',    'Adverbio temporal de futuro.'),
        ('es', 'sintaxis.adverbio.presente.hoy',    'presente',  'Adverbio temporal de presente.'),
        ('es', 'sintaxis.adverbio.presente.ahora',  'presente',  'Adverbio temporal de presente.'),
        ('es', 'sintaxis.adverbio.contexto.siempre','contexto',  'Adverbio contextual.'),
        ('es', 'sintaxis.adverbio.contexto.ya',     'contexto',  'Adverbio contextual.'),
        ('es', 'sintaxis.adverbio.contexto.también','contexto',  'Adverbio contextual.'),

        -- Sintaxis del español: determinantes posesivos (concepto|numero).
        ('es', 'sintaxis.posesivo.mi',       'yo|singular',       'Posesivo de primera persona singular.'),
        ('es', 'sintaxis.posesivo.mis',      'yo|plural',         'Posesivo de primera persona singular, poseido plural.'),
        ('es', 'sintaxis.posesivo.tu',       'tu_usted|singular', 'Posesivo de segunda persona singular.'),
        ('es', 'sintaxis.posesivo.tus',      'tu_usted|plural',   'Posesivo de segunda persona singular, poseido plural.'),
        ('es', 'sintaxis.posesivo.su',       'el_ella|singular',  'Posesivo de tercera persona singular o plural.'),
        ('es', 'sintaxis.posesivo.sus',      'el_ella|plural',    'Posesivo de tercera persona, poseido plural.'),
        ('es', 'sintaxis.posesivo.nuestro',  'nosotros|singular', 'Posesivo de primera persona plural.'),
        ('es', 'sintaxis.posesivo.nuestra',  'nosotros|singular', 'Posesivo de primera persona plural femenino.'),
        ('es', 'sintaxis.posesivo.nuestros', 'nosotros|plural',   'Posesivo de primera persona plural, poseido plural.'),
        ('es', 'sintaxis.posesivo.nuestras', 'nosotros|plural',   'Posesivo de primera persona plural femenino, poseido plural.'),

        -- Sintaxis del español: pronombres clíticos de objeto.
        ('es', 'sintaxis.clitico.me',  'yo',          'Pronombre clitico de objeto 1a sg.'),
        ('es', 'sintaxis.clitico.te',  'tu_usted',    'Pronombre clitico de objeto 2a sg.'),
        ('es', 'sintaxis.clitico.nos', 'nosotros',    'Pronombre clitico de objeto 1a pl.'),
        ('es', 'sintaxis.clitico.lo',  'el_ella',     'Pronombre clitico de objeto 3a sg.'),
        ('es', 'sintaxis.clitico.la',  'el_ella',     'Pronombre clitico de objeto 3a sg femenino.'),
        ('es', 'sintaxis.clitico.los', 'ellos_ellas', 'Pronombre clitico de objeto 3a pl.'),
        ('es', 'sintaxis.clitico.las', 'ellos_ellas', 'Pronombre clitico de objeto 3a pl femenino.'),

        -- Sintaxis del español: valencia verbal por concepto.
        ('es', 'sintaxis.valencia.querer',    'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.ver',       'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.enviar',    'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.esperar',   'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.escuchar',  'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.visitar',   'transitivo',   'Verbo transitivo.'),
        ('es', 'sintaxis.valencia.ser_estar', 'copulativo',   'Verbo copulativo.'),
        ('es', 'sintaxis.valencia.venir',     'intransitivo', 'Verbo intransitivo.'),
        ('es', 'sintaxis.valencia.hablar',    'intransitivo', 'Verbo intransitivo.'),

        -- Sintaxis del español: reglas de desinencia plural de sustantivos.
        ('es', 'sintaxis.plural.regla.ces', 'z', 'Sustantivos terminados en -z forman plural en -ces (luces -> luz).'),
        ('es', 'sintaxis.plural.regla.es',  '',  'Sustantivos terminados en consonante forman plural en -es (hogares -> hogar).'),
        ('es', 'sintaxis.plural.regla.s',   '',  'Sustantivos terminados en vocal forman plural en -s (naves -> nave).'),

        -- Sintaxis del español: rasgos de pronombres y sujeto tácito.
        ('es', 'sintaxis.pronombre.yo',          '1|singular', 'Rasgos gramaticales del pronombre yo.'),
        ('es', 'sintaxis.pronombre.tu_usted',    '2|singular', 'Rasgos gramaticales de tu/usted.'),
        ('es', 'sintaxis.pronombre.el_ella',     '3|singular', 'Rasgos gramaticales de el/ella.'),
        ('es', 'sintaxis.pronombre.nosotros',    '1|plural',   'Rasgos gramaticales de nosotros/nosotras.'),
        ('es', 'sintaxis.pronombre.ustedes',     '3|plural',   'Rasgos gramaticales de ustedes (concordancia 3a plural).'),
        ('es', 'sintaxis.pronombre.ellos_ellas', '3|plural',   'Rasgos gramaticales de ellos/ellas.'),

        ('es', 'sintaxis.sujeto_tacito.1.singular', 'yo',          'Sujeto tacito 1a persona singular.'),
        ('es', 'sintaxis.sujeto_tacito.2.singular', 'tu_usted',    'Sujeto tacito 2a persona singular.'),
        ('es', 'sintaxis.sujeto_tacito.3.singular', 'el_ella',     'Sujeto tacito 3a persona singular.'),
        ('es', 'sintaxis.sujeto_tacito.1.plural',   'nosotros',    'Sujeto tacito 1a persona plural.'),
        ('es', 'sintaxis.sujeto_tacito.2.plural',   'ustedes',     'Sujeto tacito 2a persona plural.'),
        ('es', 'sintaxis.sujeto_tacito.3.plural',   'ellos_ellas', 'Sujeto tacito 3a persona plural.'),

        -- Sintaxis del español: interrogativos y signos de oración.
        ('es', 'sintaxis.interrogativo.pregunta_que',     'que',     'Interrogativo de objeto o cualidad.'),
        ('es', 'sintaxis.interrogativo.pregunta_cuando',  'cuando',  'Interrogativo temporal.'),
        ('es', 'sintaxis.interrogativo.pregunta_donde',   'donde',   'Interrogativo locativo.'),
        ('es', 'sintaxis.interrogativo.pregunta_cuantos', 'cuantos', 'Interrogativo cuantitativo.'),
        ('es', 'sintaxis.interrogativo.pregunta_quien',   'quien',   'Interrogativo de persona.'),
        ('es', 'sintaxis.interrogativo.sujeto.pregunta_quien', '1',  'Quien sin preposicion actua como sujeto interrogativo.'),

        ('es', 'sintaxis.signo.pregunta.apertura', '¿', 'Signo de apertura de pregunta.'),
        ('es', 'sintaxis.signo.pregunta.cierre',   '?', 'Signo de cierre de pregunta.'),
        ('es', 'sintaxis.signo.fin.punto',         '.', 'Punto final de oracion.'),
        ('es', 'sintaxis.signo.separador.coma',    ',', 'Coma separadora.'),

                -- Reglas de desambiguacion de clusividad.
        ('es', 'sintaxis.clusividad.tiempo.tgPreterito', 'exclusivo', 'Heuristica de clusividad en preterito.'),
        ('es', 'sintaxis.clusividad.tiempo.tgImperfecto', 'exclusivo', 'Heuristica de clusividad en imperfecto.'),
        ('es', 'sintaxis.clusividad.tiempo.tgProspectivoPasado', 'exclusivo', 'Heuristica de clusividad en pasado prospectivo.'),
        ('es', 'sintaxis.clusividad.objeto_segunda', 'exclusivo', 'El interlocutor aparece como objeto.'),
        ('es', 'sintaxis.clusividad.defecto', 'inclusivo', 'Interpretacion predeterminada del proyecto.'),

        -- Destino Kethari: distinción clusiva documentada en BD (sin hardcoding en Nim).
        ('kethari', 'pronombre.nosotros.inclusivo', 'anul', 'an + ul: nosotros inclusivo (incluye al oyente; senales dia 2 y 7).'),
        ('kethari', 'pronombre.nosotros.exclusivo', 'anir', 'an + ir: nosotros exclusivo (excluye al oyente; senales dia 1, 4 y 10).'),
        -- Politica de evidencialidad predeterminada de Ozh.
        ('ozh', 'evidencial.defecto', 'evidencial.reportado', 'D017: politica del proyecto cuando la evidencia no esta especificada.'),


        -- Destino Ozh: posición explícita del número antes del sustantivo.
        ('ozh', 'numero.posicion', 'antes_sustantivo', 'En Ozh el numero antecede al sustantivo (ej. ois-ulo gor, sab drum).')
)
INSERT INTO reglas (
    version_id, idioma, clave, valor, fuente_id, estado, fundamento
)
SELECT
    cm.destino,
    n.idioma,
    n.clave,
    n.valor,
    NULL,
    'documentada',
    n.fundamento
FROM nuevas_reglas n
CROSS JOIN contexto_motor cm;

DROP TABLE contexto_motor;

COMMIT;
