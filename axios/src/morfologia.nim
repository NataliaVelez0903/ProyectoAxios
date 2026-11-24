import std/strutils
import normalizador

type
  InterpretacionVerbal* = object
    forma*: string
    infinitivo*: string
    raiz*: string
    terminacion*: string
    persona*: int
    numero*: string
    tiempo*: string
    coincidenciaExacta*: bool


proc seleccionarVerbosRegulares*(
  vocabulario: openArray[string]
): seq[string] =

  let verbosRegulares = [
    "escuchar",
    "esperar",
    "hablar",
    "llegar",
    "visitar"
  ]

  for palabra in vocabulario:
    if palabra in verbosRegulares:
      if palabra notin result:
        result.add(palabra)


proc generarFormasRegulares*(
  verbos: openArray[string],
  reglas: openArray[tuple[clave, valor: string]]
): seq[InterpretacionVerbal] =

  for verbo in verbos:

    if verbo.len <= 2:
      continue

    let grupo = verbo[^2 .. ^1]

    if grupo notin ["ar", "er", "ir"]:
      continue

    let raiz = verbo[0 ..< verbo.len - 2]

    # Agregamos el infinitivo.
    result.add(InterpretacionVerbal(
      forma: verbo,
      infinitivo: verbo,
      raiz: raiz,
      terminacion: grupo,
      persona: 0,
      numero: "no_aplica",
      tiempo: "infinitivo"
    ))

    # Generamos las conjugaciones.
    for regla in reglas:

      let partes = regla.clave.split('.')

      if partes.len != 6:
        continue

      if partes[0] != "morfologia":
        continue

      if partes[1] != "regular":
        continue

      if partes[2] != grupo:
        continue

      let tiempo = partes[3]
      let persona = parseInt(partes[4])
      let numero = partes[5]
      let terminacion = regla.valor

      var forma = raiz & terminacion

      # Ajuste ortografico de verbos terminados en gar.
      # Por ejemplo: llegar -> llegue con tilde.
      if verbo.endsWith("gar") and
         tiempo == "preterito" and
         persona == 1 and
         numero == "singular":

        forma = raiz & "u" & terminacion

      result.add(InterpretacionVerbal(
        forma: forma,
        infinitivo: verbo,
        raiz: raiz,
        terminacion: terminacion,
        persona: persona,
        numero: numero,
        tiempo: tiempo
      ))


proc analizarVerbo*(
  palabra: string,
  formasVerbales: openArray[InterpretacionVerbal],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[InterpretacionVerbal] =

  let entrada = normalizarBasico(palabra)

  let claveEntrada = crearClaveBusqueda(
    entrada,
    reglasNormalizacion
  )

  for forma in formasVerbales:

    let claveForma = crearClaveBusqueda(
      forma.forma,
      reglasNormalizacion
    )

    let exacta = entrada == forma.forma

    # Si la entrada tiene tilde, respetamos esa escritura.
    # Si no tiene tilde, conservamos posibles interpretaciones.
    if exacta or (
      entrada == claveEntrada and
      claveEntrada == claveForma
    ):

      var interpretacion = forma

      interpretacion.coincidenciaExacta = exacta

      result.add(interpretacion)