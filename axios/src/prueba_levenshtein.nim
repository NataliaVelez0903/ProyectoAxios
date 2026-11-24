import levenshtein

proc main() =

  let casos = [
    ("agua", "agua", 0),
    ("aguat", "agua", 1),
    ("llegn", "llegan", 1),
    ("caza", "casa", 1),
    ("agau", "agua", 2),
    ("paz", "agua", 4),
    ("camion", "camión", 1),
    ("ano", "año", 1),
    ("", "agua", 4),
    ("agua", "", 4),
    ("", "", 0)
  ]

  for caso in casos:

    let distancia = distanciaLevenshtein(
      caso[0],
      caso[1]
    )

    doAssert distancia == caso[2],
      "Distancia incorrecta entre: " &
      caso[0] & " y " & caso[1]

    echo caso[0], " -> ", caso[1],
         " | Distancia: ", distancia

  doAssert distanciaLevenshtein("agua", "agau") ==
    distanciaLevenshtein("agau", "agua")

  echo ""
  echo "Pruebas de Levenshtein: OK"

when isMainModule:
  main()
