import std/unicode

proc distanciaLevenshtein*(
  palabraA: string,
  palabraB: string
): int =

  let a = palabraA.toRunes()
  let b = palabraB.toRunes()

  let filas = a.len + 1
  let columnas = b.len + 1

  var matriz = newSeq[seq[int]](filas)

  for i in 0 ..< filas:
    matriz[i] = newSeq[int](columnas)

  for i in 0 ..< filas:
    matriz[i][0] = i

  for j in 0 ..< columnas:
    matriz[0][j] = j

  for i in 1 .. a.len:
    for j in 1 .. b.len:

      let costo =
        if a[i - 1] == b[j - 1]:
          0
        else:
          1

      let eliminacion = matriz[i - 1][j] + 1
      let insercion = matriz[i][j - 1] + 1
      let sustitucion = matriz[i - 1][j - 1] + costo

      matriz[i][j] = min(
        eliminacion,
        min(insercion, sustitucion)
      )

  result = matriz[a.len][b.len]
