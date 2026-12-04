# AXIOS - ventana principal y navegacion (Win32, sin dependencias externas).
when not defined(windows):
  {.error: "La interfaz grafica se compila en Windows.".}

import std/[widestrs, strutils]
import estilos
import controlador
import vistas/traductor
import vistas/retrotraductor
import vistas/historial
import vistas/diccionario
import vistas/carga_conocimiento

type
  Handle = pointer
  VentanaProc = proc(h: Handle, msg: uint32, wp: uint, lp: int): int {.stdcall.}
  ClaseVentana {.bycopy.} = object
    estilo: uint32
    procedimiento: VentanaProc
    extraClase, extraVentana: int32
    instancia, icono, cursor, fondo: Handle
    menu, nombre: WideCString
  Rectangulo {.bycopy.} = object
    izquierda, arriba, derecha, abajo: int32
  DibujoControl {.bycopy.} = object
    tipoControl, idControl, idItem, accion, estado: uint32
    ventana, dc: Handle
    rect: Rectangulo
    datos: uint
  Punto {.bycopy.} = object
    x, y: int32
  Mensaje {.bycopy.} = object
    hwnd: Handle
    mensaje: uint32
    wp: uint
    lp: int
    tiempo: uint32
    punto: Punto
    privado: uint32

proc GetModuleHandleW(nombre: WideCString): Handle {.stdcall, dynlib: "kernel32.dll", importc.}
proc RegisterClassW(clase: ptr ClaseVentana): uint16 {.stdcall, dynlib: "user32.dll", importc.}
proc CreateWindowExW(ex: uint32, clase, titulo: WideCString, estilo: uint32,
    x, y, ancho, alto: int32, padre, menu, instancia, datos: Handle): Handle {.stdcall, dynlib: "user32.dll", importc.}
proc DefWindowProcW(h: Handle, msg: uint32, wp: uint, lp: int): int {.stdcall, dynlib: "user32.dll", importc.}
proc LoadCursorW(instancia: Handle, nombre: WideCString): Handle {.stdcall, dynlib: "user32.dll", importc.}
proc ShowWindow(h: Handle, modo: int32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc UpdateWindow(h: Handle): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc GetMessageW(m: ptr Mensaje, h: Handle, minimo, maximo: uint32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc TranslateMessage(m: ptr Mensaje): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc DispatchMessageW(m: ptr Mensaje): int {.stdcall, dynlib: "user32.dll", importc.}
proc PostQuitMessage(codigo: int32) {.stdcall, dynlib: "user32.dll", importc.}
proc SendMessageW(h: Handle, msg: uint32, wp: uint, lp: int): int {.stdcall, dynlib: "user32.dll", importc.}
proc GetWindowTextLengthW(h: Handle): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc GetWindowTextW(h: Handle, texto: WideCString, capacidad: int32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc EnableWindow(h: Handle, habilitar: int32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc SetFocus(h: Handle): Handle {.stdcall, dynlib: "user32.dll", importc.}
proc SetWindowTextW(h: Handle, texto: WideCString): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc MessageBoxW(h: Handle, texto, titulo: WideCString, flags: uint32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc GetClientRect(h: Handle, rect: ptr Rectangulo): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc FillRect(dc: Handle, rect: ptr Rectangulo, brocha: Handle): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc DrawTextW(dc: Handle, texto: WideCString, cantidad: int32, rect: ptr Rectangulo, formato: uint32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc DrawFocusRect(dc: Handle, rect: ptr Rectangulo): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc InvalidateRect(h: Handle, rect: ptr Rectangulo, borrar: int32): int32 {.stdcall, dynlib: "user32.dll", importc.}
proc SelectObject(dc, objeto: Handle): Handle {.stdcall, dynlib: "gdi32.dll", importc.}
proc SetBkMode(dc: Handle, modo: int32): int32 {.stdcall, dynlib: "gdi32.dll", importc.}
proc CreateSolidBrush(color: uint32): Handle {.stdcall, dynlib: "gdi32.dll", importc.}
proc SetTextColor(dc: Handle, color: uint32): uint32 {.stdcall, dynlib: "gdi32.dll", importc.}
proc SetBkColor(dc: Handle, color: uint32): uint32 {.stdcall, dynlib: "gdi32.dll", importc.}
proc DeleteObject(h: Handle): int32 {.stdcall, dynlib: "gdi32.dll", importc.}
proc GetStockObject(indice: int32): Handle {.stdcall, dynlib: "gdi32.dll", importc.}
proc CreateFontW(alto, ancho, escapement, orientacion, peso: int32,
    italica, subrayado, tachado, charset, precision, clip, calidad, familia: uint32,
    nombre: WideCString): Handle {.stdcall, dynlib: "gdi32.dll", importc.}

const
  wsChild = 0x40000000'u32
  wsVisible = 0x10000000'u32
  wsTab = 0x00010000'u32
  wmDestroy = 0x0002'u32
  wmCommand = 0x0111'u32
  wmSetFont = 0x0030'u32
  wmEraseBkgnd = 0x0014'u32
  wmDrawItem = 0x002B'u32
  wmCtlColorBtn = 0x0135'u32
  wmCtlColorEdit = 0x0133'u32
  wmCtlColorStatic = 0x0138'u32
  primerId = 100
  wsVScroll = 0x00200000'u32
  borde = 0x00000200'u32
  idTraducir = 200
  idLimpiar = 201
  idCopiar = 202
  idRetrotraducir = 210
  idLimpiarRetro = 211
  idCopiarRetro = 212
  idConsultarHistorial = 220
  idLimpiarHistorial = 221
  idCopiarHistorial = 222
  idBuscarDiccionario = 230
  idLimpiarDiccionario = 231
  idCopiarDiccionario = 232
  idCargarConocimiento = 240
  idLimpiarCarga = 241
  idCopiarCarga = 242
  cbAddString = 0x0143'u32
  cbGetCurSel = 0x0147'u32
  cbSetCurSel = 0x014E'u32
  bmGetCheck = 0x00F0'u32
  emSetSel = 0x00B1'u32
  emSetLimitText = 0x00C5'u32
  wmCopy = 0x0301'u32

var
  instancia, principal, fondo, fondoMenu, fondoPanel: Handle
  fondoAccion, fondoSecundario, fondoPresionado: Handle
  etiquetasMenu: seq[Handle]
  vistaActiva = 0
  fuenteNormal, fuenteGrande, fuenteTitulo: Handle
  marca, tituloVista, descripcionVista, estadoVista: Handle
  botones: array[nombresVistas.len, Handle]
  controlesTraductor, controlesRetro, controlesHistorial, controlesDiccionario, controlesCarga: seq[Handle]
  campoBD, campoEntrada, campoEvidencia, campoTraza, campoSalida, botonTraducir: Handle
  campoResultadoK, campoResultadoO, estadoTraduccion: Handle
  campoBDRetro, campoEntradaRetro, campoIdiomaRetro, campoTrazaRetro, campoSalidaRetro, botonRetro: Handle
  campoBDHistorial, campoFechaHistorial, campoSalidaHistorial, botonHistorial: Handle
  campoBDDiccionario, campoTerminoDiccionario, campoFechaDiccionario, campoSalidaDiccionario, botonDiccionario: Handle
  campoBDCarga, campoArchivoCarga, campoFechaCarga, campoSalidaCarga, botonCarga: Handle

proc fuente(alto, peso: int32): Handle =
  let nombre = newWideCString("Segoe UI")
  result = CreateFontW(alto, 0, 0, 0, peso, 0, 0, 0, 1, 0, 0, 5, 0, nombre)
  if result == nil:
    result = GetStockObject(17)

proc ponerTexto(h: Handle, texto: string) =
  let w = newWideCString(texto)
  discard SetWindowTextW(h, w)

proc control(clase, texto: string, x, y, ancho, alto: int32,
             estilo: uint32 = 0, id: int = 0, tipoFuente: Handle = nil, ex: uint32 = 0): Handle =
  let c = newWideCString(clase)
  let t = newWideCString(texto)
  # Solo botones de accion y navegacion; checkbox conserva estilo nativo.
  let estiloFinal = if clase == "BUTTON" and id >= primerId:
    estilo or 0x0000000B'u32 # BS_OWNERDRAW
  else: estilo
  result = CreateWindowExW(ex, c, t, wsChild or wsVisible or estiloFinal,
    x, y, ancho, alto, principal, cast[Handle](id), instancia, nil)
  if result == nil:
    raise newException(OSError, "No se pudo crear el control: " & clase)
  let f = if tipoFuente == nil: fuenteNormal else: tipoFuente
  discard SendMessageW(result, wmSetFont, cast[uint](f), 1)

proc leerTexto(h: Handle): string =
  let n = GetWindowTextLengthW(h)
  if n <= 0: return ""
  var buffer = newWideCString(int(n) + 1)
  discard GetWindowTextW(h, buffer, n + 1)
  result = $buffer

proc mostrarSalida(texto: string) =
  let resumen = resumirTraduccion(texto)
  ponerTexto(campoResultadoK, resumen.kethari)
  ponerTexto(campoResultadoO, resumen.ozh)
  if texto.len == 0:
    ponerTexto(estadoTraduccion, "Sin traducción todavía.")
  elif resumen.estado.len == 0:
    ponerTexto(estadoTraduccion, "Sin resumen final. Consulta el detalle del motor.")
  else:
    ponerTexto(estadoTraduccion, resumen.estado)
  ponerTexto(campoSalida, texto.replace("\r\n", "\n").replace("\n", "\r\n"))

proc crearTraductor() =
  let x = inicioContenido + 18
  let ancho = anchoContenido - 36
  controlesTraductor.add(control("STATIC", "Base SQLite (ruta relativa o absoluta)", x, 170, ancho, 22))
  campoBD = control("EDIT", basePredeterminada(), x, 193, ancho, 26,
    wsTab or 0x80'u32, ex = borde)
  controlesTraductor.add(campoBD)
  controlesTraductor.add(control("STATIC", "Oración en español", x, 228, ancho, 22))
  campoEntrada = control("EDIT", "¿Quieres agua?", x, 251, ancho, 48,
    wsTab or wsVScroll or 0x44'u32, ex = borde)
  controlesTraductor.add(campoEntrada)
  campoEvidencia = control("COMBOBOX", "", x, 311, 170, 160,
    wsTab or wsVScroll or 3'u32)
  for opcion in ["Evidencia automática", "Directa", "Reportada", "Inferida"]:
    let w = newWideCString(opcion)
    discard SendMessageW(campoEvidencia, cbAddString, 0, cast[int](toWideCString(w)))
  discard SendMessageW(campoEvidencia, cbSetCurSel, 0, 0)
  controlesTraductor.add(campoEvidencia)
  campoTraza = control("BUTTON", "Traza", x + 180, 310, 85, 30, wsTab or 3'u32)
  controlesTraductor.add(campoTraza)
  botonTraducir = control("BUTTON", "Traducir", x + 270, 310, 115, 30, wsTab, idTraducir)
  controlesTraductor.add(botonTraducir)
  controlesTraductor.add(control("BUTTON", "Limpiar", x + 395, 310, 105, 30, wsTab, idLimpiar))
  controlesTraductor.add(control("BUTTON", "Copiar salida", x + 510, 310, 139, 30, wsTab, idCopiar))
  let mitad = (ancho - 16) div 2
  controlesTraductor.add(control("STATIC", "KETHARI", x, 352, mitad, 22))
  controlesTraductor.add(control("STATIC", "OZH", x + mitad + 16, 352, mitad, 22))
  campoResultadoK = control("EDIT", "", x, 375, mitad, 59,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  campoResultadoO = control("EDIT", "", x + mitad + 16, 375, mitad, 59,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  for campo in [campoResultadoK, campoResultadoO]:
    discard SendMessageW(campo, emSetLimitText, 0x7ffffffe'u, 0)
    controlesTraductor.add(campo)
  estadoTraduccion = control("STATIC", "Sin traducción todavía.", x, 440, ancho, 25)
  controlesTraductor.add(estadoTraduccion)
  controlesTraductor.add(control("STATIC", "Detalle del motor / traza completa", x, 470, ancho, 22))
  campoSalida = control("EDIT", "", x, 493, ancho, 82,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  discard SendMessageW(campoSalida, emSetLimitText, 0x7ffffffe'u, 0)
  controlesTraductor.add(campoSalida)

proc mostrarSalidaRetro(texto: string) =
  ponerTexto(campoSalidaRetro, texto.replace("\r\n", "\n").replace("\n", "\r\n"))

proc crearRetrotraductor() =
  let x = inicioContenido + 18
  let ancho = anchoContenido - 36
  controlesRetro.add(control("STATIC", "Base SQLite (ruta relativa o absoluta)", x, 170, ancho, 22))
  campoBDRetro = control("EDIT", basePredeterminada(), x, 193, ancho, 26,
    wsTab or 0x80'u32, ex = borde)
  controlesRetro.add(campoBDRetro)
  controlesRetro.add(control("STATIC", "Oración en Kethari u Ozh", x, 228, ancho, 22))
  campoEntradaRetro = control("EDIT", "an dahl thal", x, 251, ancho, 48,
    wsTab or wsVScroll or 0x44'u32, ex = borde)
  controlesRetro.add(campoEntradaRetro)
  campoIdiomaRetro = control("COMBOBOX", "", x, 311, 150, 160,
    wsTab or wsVScroll or 3'u32)
  for opcion in ["Kethari", "Ozh"]:
    let w = newWideCString(opcion)
    discard SendMessageW(campoIdiomaRetro, cbAddString, 0, cast[int](toWideCString(w)))
  discard SendMessageW(campoIdiomaRetro, cbSetCurSel, 0, 0)
  controlesRetro.add(campoIdiomaRetro)
  campoTrazaRetro = control("BUTTON", "Traza", x + 160, 310, 85, 30, wsTab or 3'u32)
  controlesRetro.add(campoTrazaRetro)
  botonRetro = control("BUTTON", "Retrotraducir", x + 250, 310, 135, 30, wsTab, idRetrotraducir)
  controlesRetro.add(botonRetro)
  controlesRetro.add(control("BUTTON", "Limpiar", x + 395, 310, 105, 30, wsTab, idLimpiarRetro))
  controlesRetro.add(control("BUTTON", "Copiar salida", x + 510, 310, 139, 30, wsTab, idCopiarRetro))
  controlesRetro.add(control("STATIC", "Interpretaciones en español", x, 352, ancho, 22))
  campoSalidaRetro = control("EDIT", "", x, 377, ancho, 188,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  discard SendMessageW(campoSalidaRetro, emSetLimitText, 0x7ffffffe'u, 0)
  controlesRetro.add(campoSalidaRetro)

proc retrotraducir() =
  discard EnableWindow(botonRetro, 0)
  ponerTexto(estadoVista, "Recuperando interpretaciones en español...")
  discard UpdateWindow(estadoVista)
  try:
    let r = retrotraducirDesdeVista(leerTexto(campoEntradaRetro), leerTexto(campoBDRetro),
      SendMessageW(campoIdiomaRetro, cbGetCurSel, 0, 0),
      SendMessageW(campoTrazaRetro, bmGetCheck, 0, 0) == 1)
    mostrarSalidaRetro(if r.salida.len > 0: r.salida else: "El motor no produjo salida.")
    ponerTexto(estadoVista, if r.codigo == 0: "Operación terminada. Consulta el estado en la salida."
      else: "El motor terminó con código " & $r.codigo & ".")
  except CatchableError as error:
    mostrarSalidaRetro("Error: " & error.msg)
    ponerTexto(estadoVista, "No se pudo completar la operación.")
  finally:
    discard EnableWindow(botonRetro, 1)

proc traducir() =
  discard EnableWindow(botonTraducir, 0)
  ponerTexto(estadoVista, "Procesando con el motor local...")
  discard UpdateWindow(estadoVista)
  try:
    let r = traducirDesdeVista(leerTexto(campoEntrada), leerTexto(campoBD),
      SendMessageW(campoEvidencia, cbGetCurSel, 0, 0),
      SendMessageW(campoTraza, bmGetCheck, 0, 0) == 1)
    mostrarSalida(if r.salida.len > 0: r.salida else: "El motor no produjo salida.")
    ponerTexto(estadoVista, if r.codigo == 0: "Operación terminada. Consulta el estado en la salida."
      else: "El motor terminó con código " & $r.codigo & ".")
  except CatchableError as error:
    mostrarSalida("Error: " & error.msg)
    ponerTexto(estadoVista, "No se pudo completar la operación.")
  finally:
    discard EnableWindow(botonTraducir, 1)

proc mostrarSalidaHistorial(texto: string) =
  ponerTexto(campoSalidaHistorial, texto.replace("\r\n", "\n").replace("\n", "\r\n"))

proc crearHistorial() =
  let x = inicioContenido + 18
  let ancho = anchoContenido - 36
  controlesHistorial.add(control("STATIC", "Base SQLite (ruta relativa o absoluta)", x, 170, ancho, 22))
  campoBDHistorial = control("EDIT", basePredeterminada(), x, 193, ancho, 26,
    wsTab or 0x80'u32, ex = borde)
  controlesHistorial.add(campoBDHistorial)
  controlesHistorial.add(control("STATIC", "Desde (AAAA-MM-DD; vacío para consultar todo)", x, 228, ancho, 22))
  campoFechaHistorial = control("EDIT", "", x, 251, 160, 28, wsTab or 0x80'u32, ex = borde)
  controlesHistorial.add(campoFechaHistorial)
  botonHistorial = control("BUTTON", "Consultar", x + 180, 250, 125, 30, wsTab, idConsultarHistorial)
  controlesHistorial.add(botonHistorial)
  controlesHistorial.add(control("BUTTON", "Limpiar", x + 315, 250, 105, 30, wsTab, idLimpiarHistorial))
  controlesHistorial.add(control("BUTTON", "Copiar salida", x + 430, 250, 145, 30, wsTab, idCopiarHistorial))
  controlesHistorial.add(control("STATIC", "Traducciones registradas", x, 292, ancho, 22))
  campoSalidaHistorial = control("EDIT", "", x, 317, ancho, 248,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  discard SendMessageW(campoSalidaHistorial, emSetLimitText, 0x7ffffffe'u, 0)
  controlesHistorial.add(campoSalidaHistorial)

proc consultarHistorialGUI() =
  discard EnableWindow(botonHistorial, 0)
  ponerTexto(estadoVista, "Consultando traducciones guardadas...")
  discard UpdateWindow(estadoVista)
  try:
    let r = historialDesdeVista(leerTexto(campoBDHistorial), leerTexto(campoFechaHistorial))
    mostrarSalidaHistorial(if r.salida.len > 0: r.salida else: "El motor no produjo salida.")
    ponerTexto(estadoVista, if r.codigo == 0: "Consulta terminada."
      else: "El motor terminó con código " & $r.codigo & ".")
  except CatchableError as error:
    mostrarSalidaHistorial("Error: " & error.msg)
    ponerTexto(estadoVista, "No se pudo consultar el historial.")
  finally:
    discard EnableWindow(botonHistorial, 1)

proc mostrarSalidaDiccionario(texto: string) =
  ponerTexto(campoSalidaDiccionario, texto.replace("\r\n", "\n").replace("\n", "\r\n"))

proc crearDiccionario() =
  let x = inicioContenido + 18
  let ancho = anchoContenido - 36
  controlesDiccionario.add(control("STATIC", "Base SQLite (ruta relativa o absoluta)", x, 170, ancho, 22))
  campoBDDiccionario = control("EDIT", basePredeterminada(), x, 193, ancho, 26,
    wsTab or 0x80'u32, ex = borde)
  controlesDiccionario.add(campoBDDiccionario)
  controlesDiccionario.add(control("STATIC", "Palabra o concepto a buscar", x, 228, 345, 22))
  campoTerminoDiccionario = control("EDIT", "agua", x, 251, 345, 28, wsTab or 0x80'u32, ex = borde)
  controlesDiccionario.add(campoTerminoDiccionario)
  controlesDiccionario.add(control("STATIC", "Fecha (opcional, AAAA-MM-DD)", x + 360, 228, ancho - 360, 22))
  campoFechaDiccionario = control("EDIT", "", x + 360, 251, ancho - 360, 28, wsTab or 0x80'u32, ex = borde)
  controlesDiccionario.add(campoFechaDiccionario)
  botonDiccionario = control("BUTTON", "Buscar", x, 291, 125, 30, wsTab, idBuscarDiccionario)
  controlesDiccionario.add(botonDiccionario)
  controlesDiccionario.add(control("BUTTON", "Limpiar", x + 135, 291, 105, 30, wsTab, idLimpiarDiccionario))
  controlesDiccionario.add(control("BUTTON", "Copiar salida", x + 250, 291, 145, 30, wsTab, idCopiarDiccionario))
  controlesDiccionario.add(control("STATIC", "Equivalencias y conocimiento histórico", x, 330, ancho, 22))
  campoSalidaDiccionario = control("EDIT", "", x, 354, ancho, 151,
    wsTab or wsVScroll or 0x844'u32, ex = borde)
  discard SendMessageW(campoSalidaDiccionario, emSetLimitText, 0x7ffffffe'u, 0)
  controlesDiccionario.add(campoSalidaDiccionario)

proc consultarDiccionarioGUI() =
  discard EnableWindow(botonDiccionario, 0)
  ponerTexto(estadoVista, "Consultando vocabulario...")
  discard UpdateWindow(estadoVista)
  try:
    let r = diccionarioDesdeVista(leerTexto(campoBDDiccionario),
      leerTexto(campoTerminoDiccionario), leerTexto(campoFechaDiccionario))
    mostrarSalidaDiccionario(if r.salida.len > 0: r.salida else: "El motor no produjo salida.")
    ponerTexto(estadoVista, if r.codigo == 0: "Consulta terminada. Revisa las equivalencias."
      else: "El motor terminó con código " & $r.codigo & ".")
  except CatchableError as error:
    mostrarSalidaDiccionario("Error: " & error.msg)
    ponerTexto(estadoVista, "No se pudo consultar el diccionario.")
  finally:
    discard EnableWindow(botonDiccionario, 1)

proc mostrarSalidaCarga(texto: string) =
  ponerTexto(campoSalidaCarga, texto.replace("\r\n", "\n").replace("\n", "\r\n"))

proc crearCarga() =
  let x = inicioContenido + 18
  let ancho = anchoContenido - 36
  controlesCarga.add(control("STATIC", "Base SQLite (se modificará al confirmar)", x, 170, ancho, 22))
  campoBDCarga = control("EDIT", basePredeterminada(), x, 193, ancho, 26, wsTab or 0x80'u32, ex = borde)
  controlesCarga.add(campoBDCarga)
  controlesCarga.add(control("STATIC", "Ruta del archivo de señales o correcciones", x, 228, ancho, 22))
  campoArchivoCarga = control("EDIT", "", x, 251, ancho, 26, wsTab or 0x80'u32, ex = borde)
  controlesCarga.add(campoArchivoCarga)
  controlesCarga.add(control("STATIC", "Fecha opcional (AAAA-MM-DD)", x, 286, ancho, 22))
  campoFechaCarga = control("EDIT", "", x, 309, 160, 27, wsTab or 0x80'u32, ex = borde)
  controlesCarga.add(campoFechaCarga)
  botonCarga = control("BUTTON", "Cargar", x + 170, 308, 115, 30, wsTab, idCargarConocimiento)
  controlesCarga.add(botonCarga)
  controlesCarga.add(control("BUTTON", "Limpiar", x + 295, 308, 105, 30, wsTab, idLimpiarCarga))
  controlesCarga.add(control("BUTTON", "Copiar salida", x + 410, 308, 139, 30, wsTab, idCopiarCarga))
  controlesCarga.add(control("STATIC", "Resultado de la carga", x, 352, ancho, 22))
  campoSalidaCarga = control("EDIT", "", x, 377, ancho, 188, wsTab or wsVScroll or 0x844'u32, ex = borde)
  discard SendMessageW(campoSalidaCarga, emSetLimitText, 0x7ffffffe'u, 0)
  controlesCarga.add(campoSalidaCarga)

proc cargarConocimientoGUI() =
  discard EnableWindow(botonCarga, 0)
  try:
    let bd = leerTexto(campoBDCarga)
    let archivo = leerTexto(campoArchivoCarga)
    let fecha = leerTexto(campoFechaCarga)
    let argumentos = argumentosCarga(archivo, fecha)
    let mensaje = newWideCString("Esta operación modifica la base SQLite y puede crear una nueva versión.\n\nBase: " & bd & "\nArchivo: " & argumentos[1] & "\n\n¿Continuar?")
    let titulo = newWideCString("AXIOS - Confirmar carga")
    if MessageBoxW(principal, mensaje, titulo, 0x124'u32) != 6:
      ponerTexto(estadoVista, "Carga cancelada.")
      return
    ponerTexto(estadoVista, "Incorporando conocimiento...")
    discard UpdateWindow(estadoVista)
    let resultado = ejecutarMotor(argumentos, bd)
    mostrarSalidaCarga(if resultado.salida.len > 0: resultado.salida else: "El motor no produjo salida.")
    ponerTexto(estadoVista, if resultado.codigo == 0: "Carga terminada. Revisa la nueva versión."
      else: "El motor terminó con código " & $resultado.codigo & ".")
  except CatchableError as error:
    mostrarSalidaCarga("Error: " & error.msg)
    ponerTexto(estadoVista, "No se pudo realizar la carga.")
  finally:
    discard EnableWindow(botonCarga, 1)

proc cambiarVista(indice: int) =
  if indice < 0 or indice >= nombresVistas.len: return
  vistaActiva = indice
  ponerTexto(tituloVista, nombresVistas[indice])
  ponerTexto(descripcionVista, descripcionesVistas[indice])
  for c in controlesTraductor:
    discard ShowWindow(c, if indice == 0: 5 else: 0)
  for c in controlesRetro:
    discard ShowWindow(c, if indice == 1: 5 else: 0)
  for c in controlesHistorial:
    discard ShowWindow(c, if indice == 2: 5 else: 0)
  for c in controlesDiccionario:
    discard ShowWindow(c, if indice == 3: 5 else: 0)
  for c in controlesCarga:
    discard ShowWindow(c, if indice == 4: 5 else: 0)
  ponerTexto(estadoVista, if indice == 0: "Traductor listo. Motor local / SQLite."
    elif indice == 1: "Retrotraductor listo. Selecciona el idioma de origen."
    elif indice == 2: "Historial listo. Selecciona una base y consulta los registros."
    elif indice == 3: "Diccionario listo. Escribe un término y busca sus equivalencias."
    else: "Carga lista. Selecciona una base y un archivo de conocimiento.")
  for i, boton in botones:
    ponerTexto(boton, nombresVistas[i])
    discard InvalidateRect(boton, nil, 1)

proc pintarBoton(d: ptr DibujoControl): int =
  if d == nil or d.tipoControl != 4: return 0 # ODT_BUTTON
  let id = int(d.idControl)
  let esMenu = id >= primerId and id < primerId + nombresVistas.len
  let esPrincipal = id in [idTraducir, idRetrotraducir, idConsultarHistorial,
    idBuscarDiccionario, idCargarConocimiento]
  let activo = esMenu and id - primerId == vistaActiva
  let presionado = (d.estado and 1'u32) != 0
  let deshabilitado = (d.estado and 4'u32) != 0
  let brocha = if deshabilitado: fondoSecundario
               elif presionado: fondoPresionado
               elif activo or esPrincipal: fondoAccion
               elif esMenu: fondoMenu
               else: fondoSecundario
  discard FillRect(d.dc, addr d.rect, brocha)
  let tinta = if deshabilitado: colorSecundario
              elif presionado or activo or esPrincipal: colorBlanco
              elif esMenu: colorMenuTexto
              else: colorTexto
  discard SetTextColor(d.dc, tinta)
  discard SetBkMode(d.dc, 1) # TRANSPARENT
  let anterior = SelectObject(d.dc, fuenteNormal)
  var rect = d.rect
  if esMenu: rect.izquierda += 14
  let texto = newWideCString(leerTexto(d.ventana))
  let formato = if esMenu: 0x00000824'u32 else: 0x00000825'u32
  discard DrawTextW(d.dc, texto, -1, addr rect, formato)
  if anterior != nil: discard SelectObject(d.dc, anterior)
  if (d.estado and 0x10'u32) != 0:
    var foco = d.rect
    foco.izquierda += 3; foco.arriba += 3
    foco.derecha -= 3; foco.abajo -= 3
    discard DrawFocusRect(d.dc, addr foco)
  return 1

proc procedimiento(h: Handle, msg: uint32, wp: uint, lp: int): int {.stdcall.} =
  case msg
  of wmEraseBkgnd:
    if fondo != nil and fondoMenu != nil and fondoPanel != nil:
      let dc = cast[Handle](wp)
      var rect: Rectangulo
      discard GetClientRect(h, addr rect)
      discard FillRect(dc, addr rect, fondo)
      var lateral = Rectangulo(izquierda: 0, arriba: 0, derecha: inicioContenido - 22, abajo: rect.abajo)
      discard FillRect(dc, addr lateral, fondoMenu)
      var panel = Rectangulo(izquierda: inicioContenido, arriba: 146,
        derecha: inicioContenido + anchoContenido, abajo: 585)
      discard FillRect(dc, addr panel, fondoPanel)
      return 1
  of wmDrawItem:
    return pintarBoton(cast[ptr DibujoControl](lp))
  of wmCommand:
    let id = int(wp and 0xffff'u)
    if (wp shr 16) == 0 and id >= primerId and id < primerId + nombresVistas.len:
      cambiarVista(id - primerId)
      return 0
    if (wp shr 16) == 0:
      case id
      of idTraducir:
        traducir()
        return 0
      of idLimpiar:
        ponerTexto(campoEntrada, "")
        mostrarSalida("")
        ponerTexto(estadoVista, "Traductor listo.")
        discard SetFocus(campoEntrada)
        return 0
      of idCopiar:
        discard SendMessageW(campoSalida, emSetSel, 0, -1)
        discard SendMessageW(campoSalida, wmCopy, 0, 0)
        ponerTexto(estadoVista, "Salida copiada al portapapeles.")
        return 0
      of idRetrotraducir:
        retrotraducir()
        return 0
      of idLimpiarRetro:
        ponerTexto(campoEntradaRetro, "")
        mostrarSalidaRetro("")
        ponerTexto(estadoVista, "Retrotraductor listo.")
        discard SetFocus(campoEntradaRetro)
        return 0
      of idCopiarRetro:
        discard SendMessageW(campoSalidaRetro, emSetSel, 0, -1)
        discard SendMessageW(campoSalidaRetro, wmCopy, 0, 0)
        ponerTexto(estadoVista, "Salida copiada al portapapeles.")
        return 0
      of idConsultarHistorial:
        consultarHistorialGUI()
        return 0
      of idLimpiarHistorial:
        ponerTexto(campoFechaHistorial, "")
        mostrarSalidaHistorial("")
        ponerTexto(estadoVista, "Historial listo.")
        discard SetFocus(campoFechaHistorial)
        return 0
      of idCopiarHistorial:
        discard SendMessageW(campoSalidaHistorial, emSetSel, 0, -1)
        discard SendMessageW(campoSalidaHistorial, wmCopy, 0, 0)
        ponerTexto(estadoVista, "Salida copiada al portapapeles.")
        return 0
      of idBuscarDiccionario:
        consultarDiccionarioGUI()
        return 0
      of idLimpiarDiccionario:
        ponerTexto(campoTerminoDiccionario, "")
        ponerTexto(campoFechaDiccionario, "")
        mostrarSalidaDiccionario("")
        ponerTexto(estadoVista, "Diccionario listo.")
        discard SetFocus(campoTerminoDiccionario)
        return 0
      of idCopiarDiccionario:
        discard SendMessageW(campoSalidaDiccionario, emSetSel, 0, -1)
        discard SendMessageW(campoSalidaDiccionario, wmCopy, 0, 0)
        ponerTexto(estadoVista, "Salida copiada al portapapeles.")
        return 0
      of idCargarConocimiento:
        cargarConocimientoGUI()
        return 0
      of idLimpiarCarga:
        ponerTexto(campoArchivoCarga, "")
        ponerTexto(campoFechaCarga, "")
        mostrarSalidaCarga("")
        ponerTexto(estadoVista, "Carga de conocimiento lista.")
        discard SetFocus(campoArchivoCarga)
        return 0
      of idCopiarCarga:
        discard SendMessageW(campoSalidaCarga, emSetSel, 0, -1)
        discard SendMessageW(campoSalidaCarga, wmCopy, 0, 0)
        ponerTexto(estadoVista, "Salida copiada al portapapeles.")
        return 0
      else: discard
  of wmCtlColorStatic, wmCtlColorBtn, wmCtlColorEdit:
    if fondo != nil:
      let dc = cast[Handle](wp)
      let etiqueta = cast[Handle](lp)
      if etiqueta in etiquetasMenu:
        discard SetTextColor(dc, if etiqueta == marca: colorBlanco else: colorMenuTexto)
        discard SetBkColor(dc, colorMenu)
        return cast[int](fondoMenu)
      let enPanel = etiqueta in controlesTraductor or etiqueta in controlesRetro or
        etiqueta in controlesHistorial or etiqueta in controlesDiccionario or etiqueta in controlesCarga
      let color = if etiqueta == estadoVista: colorSecundario else: colorTexto
      discard SetTextColor(dc, color)
      if enPanel:
        discard SetBkColor(dc, colorBlanco)
        return cast[int](fondoPanel)
      discard SetBkColor(dc, colorFondo)
      return cast[int](fondo)
  of wmDestroy:
    PostQuitMessage(0)
    return 0
  else: discard
  result = DefWindowProcW(h, msg, wp, lp)

proc main() =
  instancia = GetModuleHandleW(nil)
  fondo = CreateSolidBrush(colorFondo)
  fondoMenu = CreateSolidBrush(colorMenu)
  fondoPanel = CreateSolidBrush(colorBlanco)
  fondoAccion = CreateSolidBrush(colorAcento)
  fondoSecundario = CreateSolidBrush(colorBoton)
  fondoPresionado = CreateSolidBrush(colorAcentoOscuro)
  fuenteNormal = fuente(-17, 400)
  fuenteGrande = fuente(-30, 700)
  fuenteTitulo = fuente(-25, 600)
  let nombre = newWideCString("AxiosVentanaModular")
  let titulo = newWideCString("AXIOS | Procesadores de lenguaje")
  var clase = ClaseVentana(procedimiento: procedimiento, instancia: instancia,
    cursor: LoadCursorW(nil, cast[WideCString](32512)), fondo: fondo, nombre: nombre)
  if RegisterClassW(addr clase) == 0:
    raise newException(OSError, "No se pudo registrar la ventana AXIOS.")
  principal = CreateWindowExW(0, nombre, titulo, 0x00CA0000'u32,
    60, 40, anchoVentana, altoVentana, nil, nil, instancia, nil)
  if principal == nil:
    raise newException(OSError, "No se pudo abrir la ventana AXIOS.")

  marca = control("STATIC", "AXIOS", 24, 24, anchoMenu, 42, tipoFuente = fuenteGrande)
  etiquetasMenu.add(marca)
  etiquetasMenu.add(control("STATIC", "Procesadores de lenguaje", 24, 72, anchoMenu, 45))
  etiquetasMenu.add(control("STATIC", "MENÚ PRINCIPAL", 24, 125, anchoMenu, 24))
  for i, nombreVista in nombresVistas:
    botones[i] = control("BUTTON", nombreVista, 24, 150 + int32(i) * 51,
      anchoMenu, 42, wsTab, primerId + i)
  etiquetasMenu.add(control("STATIC", "MOTOR LOCAL", 24, 490, anchoMenu, 25))
  etiquetasMenu.add(control("STATIC", "Nim + SQLite", 24, 520, anchoMenu, 26))
  etiquetasMenu.add(control("STATIC", "Sin conexión a internet", 24, 548, anchoMenu, 26))

  tituloVista = control("STATIC", "", inicioContenido, 30, anchoContenido, 42,
    tipoFuente = fuenteTitulo)
  descripcionVista = control("STATIC", "", inicioContenido, 84, anchoContenido, 48)
  estadoVista = control("STATIC", "", inicioContenido, 610, anchoContenido, 45)

  crearTraductor()
  crearRetrotraductor()
  crearHistorial()
  crearDiccionario()
  crearCarga()
  cambiarVista(0)
  discard ShowWindow(principal, 5)
  discard UpdateWindow(principal)
  var m: Mensaje
  while true:
    let codigo = GetMessageW(addr m, nil, 0, 0)
    if codigo == 0: break
    if codigo < 0: raise newException(OSError, "Error en el ciclo de mensajes.")
    discard TranslateMessage(addr m)
    discard DispatchMessageW(addr m)

  let stock = GetStockObject(17)
  for f in [fuenteNormal, fuenteGrande, fuenteTitulo]:
    if f != nil and f != stock: discard DeleteObject(f)
  for brocha in [fondoMenu, fondoPanel, fondoAccion, fondoSecundario, fondoPresionado]:
    if brocha != nil: discard DeleteObject(brocha)
  # La brocha de fondo sigue asociada a la clase hasta su desregistro.

when isMainModule:
  try:
    main()
  except CatchableError as error:
    let mensaje = newWideCString(error.msg)
    let titulo = newWideCString("AXIOS - Error")
    discard MessageBoxW(nil, mensaje, titulo, 0x10'u32)
    quit(1)
