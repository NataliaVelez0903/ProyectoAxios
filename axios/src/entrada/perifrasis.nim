import lexico
import morfologia
import normalizador

type
  InterpretacionPerifrasis* = object
    texto*: string
    auxiliar*: InterpretacionVerbal
    principal*: InterpretacionVerbal
    persona*: int
    numero*: string
    tiempo*: string
    inicio*: int
    fin*: int
    desdeToken*: int
    hastaToken*: int
    requiereContexto*: bool


proc buscarRegla(
  clave: string,
  reglas: openArray[tuple[clave, valor: string]]
): string =

  for regla in reglas:
    if regla.clave == clave:
      return regla.valor

  result = ""


proc analizarPerifrasis*(
  tokens: openArray[Token],
  formasVerbales: openArray[InterpretacionVerbal],
  reglasMorfologicas: openArray[tuple[clave, valor: string]],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[InterpretacionPerifrasis] =

  let prefijo = "morfologia.perifrasis.ir_a_infinitivo."

  let infinitivoAuxiliar = buscarRegla(
    prefijo & "auxiliar",
    reglasMorfologicas
  )

  let enlace = buscarRegla(
    prefijo & "enlace",
    reglasMorfologicas
  )

  if infinitivoAuxiliar.len == 0 or enlace.len == 0:
    raise newException(
      ValueError,
      "No se encontraron las reglas de perifrasis"
    )

  if tokens.len < 3:
    return

  for i in 0 .. (tokens.len - 3):

    # Los tres elementos deben ser palabras.
    if tokens[i].tipo != tkPalabra or
       tokens[i + 1].tipo != tkPalabra or
       tokens[i + 2].tipo != tkPalabra:

      continue

    # Verificar el enlace.
    if normalizarBasico(tokens[i + 1].lexema) != enlace:
      continue

    # Analizar el verbo auxiliar.
    let auxiliares = analizarVerbo(
      tokens[i].lexema,
      formasVerbales,
      reglasNormalizacion
    )

    # Analizar el verbo principal.
    let principales = analizarVerbo(
      tokens[i + 2].lexema,
      formasVerbales,
      reglasNormalizacion
    )

    for auxiliar in auxiliares:

      if auxiliar.infinitivo != infinitivoAuxiliar:
        continue

      if auxiliar.persona == 0:
        continue

      let tiempo = buscarRegla(
        prefijo & "tiempo." & auxiliar.tiempo,
        reglasMorfologicas
      )

      if tiempo.len == 0:
        continue

      for principal in principales:

        if principal.tiempo != "infinitivo":
          continue

        let texto =
          tokens[i].lexema & " " &
          tokens[i + 1].lexema & " " &
          tokens[i + 2].lexema

        result.add(InterpretacionPerifrasis(
          texto: texto,
          auxiliar: auxiliar,
          principal: principal,
          persona: auxiliar.persona,
          numero: auxiliar.numero,
          tiempo: tiempo,
          inicio: tokens[i].inicio,
          fin: tokens[i + 2].fin,
          desdeToken: i,
          hastaToken: i + 3,
          requiereContexto: true
        ))