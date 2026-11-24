import std/[options, strutils]
import normalizador

type
  FichaNumero* = object
    grupo*: string
    valor*: Option[int]

proc buscarNumero*(
  palabra: string,
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): Option[FichaNumero] =
  let claveEntrada = crearClaveBusqueda(
    palabra,
    reglasNormalizacion
  )

  for regla in reglasNumericas:
    let partes = regla.clave.split('.')

    # Esperamos claves como: numero.simple.quince
    if partes.len != 3:
      continue

    if partes[0] != "numero" or partes[1] == "limite":
      continue

    let claveDiccionario = crearClaveBusqueda(
      partes[2],
      reglasNormalizacion
    )

    if claveEntrada == claveDiccionario:
      var valor = none(int)

      if regla.valor.len > 0:
        valor = some(parseInt(regla.valor))

      return some(FichaNumero(
        grupo: partes[1],
        valor: valor
      ))

  result = none(FichaNumero)