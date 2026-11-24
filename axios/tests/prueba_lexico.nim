import lexico

proc main() =

  let tokens = tokenizar(
    "¿ cuándo llegan 15 ?"
  )

  doAssert tokens.len == 5

  doAssert tokens[0].tipo == tkSigno
  doAssert tokens[0].lexema == "¿"
  doAssert tokens[0].inicio == 0
  doAssert tokens[0].fin == 1

  doAssert tokens[1].tipo == tkPalabra
  doAssert tokens[1].lexema == "cuándo"
  doAssert tokens[1].inicio == 2
  doAssert tokens[1].fin == 8

  doAssert tokens[2].lexema == "llegan"
  doAssert tokens[2].inicio == 9
  doAssert tokens[2].fin == 15

  doAssert tokens[3].tipo == tkNumero
  doAssert tokens[3].lexema == "15"
  doAssert tokens[3].inicio == 16
  doAssert tokens[3].fin == 18

  doAssert tokens[4].lexema == "?"
  doAssert tokens[4].inicio == 19
  doAssert tokens[4].fin == 20

  for token in tokens:
    echo token.tipo, " | ",
         token.lexema, " | ",
         token.inicio, " - ",
         token.fin

  # Signos sin espacios.
  let juntos = tokenizar("¿Quién?")

  doAssert juntos.len == 3
  doAssert juntos[1].lexema == "Quién"
  doAssert juntos[1].inicio == 1
  doAssert juntos[1].fin == 6

  # Caracteres desconocidos.
  let desconocidos = tokenizar("agua @ paz")

  doAssert desconocidos.len == 3
  doAssert desconocidos[1].tipo == tkDesconocido

  # Palabras con digitos mezclados.
  let mezclados = tokenizar("abc123")

  doAssert mezclados.len == 1
  doAssert mezclados[0].tipo == tkDesconocido

  # Numeros escritos en letras.
  let numeros = tokenizar("dos mil quince")

  doAssert numeros.len == 3

  for token in numeros:
    doAssert token.tipo == tkPalabra

  # Entradas vacias.
  doAssert tokenizar("").len == 0
  doAssert tokenizar("   ").len == 0

  echo ""
  echo "Pruebas del AFD lexico: OK"


when isMainModule:
  main()