# Configuracion visual de la interfaz AXIOS.
const
  anchoVentana* = 1080'i32
  altoVentana* = 730'i32
  anchoMenu* = 200'i32
  inicioContenido* = 260'i32
  anchoContenido* = 775'i32
  colorFondo* = 0x00F8F5F1'u32 # RGB(241,245,248)
  colorMenu* = 0x002A1C14'u32 # RGB(20,28,42)
  colorMenuTexto* = 0x00E1D5CB'u32
  colorBlanco* = 0x00FFFFFF'u32
  colorBoton* = 0x00EFE7E2'u32
  colorAcentoOscuro* = 0x00AA401D'u32
  colorTexto* = 0x0030210F'u32
  colorAcento* = 0x00EB6325'u32 # COLORREF: RGB(37,99,235)
  colorSecundario* = 0x00695547'u32
  nombresVistas* = ["Traductor", "Retrotraductor", "Historial", "Diccionario", "Cargar conocimiento"]
  descripcionesVistas* = [
    "Traduce una oración en español a Kethari y Ozh.",
    "Recupera interpretaciones en español desde Kethari u Ozh.",
    "Consulta las traducciones guardadas en SQLite.",
    "Busca conceptos y sus equivalencias en los tres idiomas.",
    "Incorpora señales y nuevas versiones del conocimiento."
  ]
