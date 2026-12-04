import std/[options, strutils]

type
  TipoOracion* = enum
    toAfirmacion
    toPreguntaSiNo
    toPreguntaQue
    toPreguntaCuando
    toPreguntaDonde
    toPreguntaCuantos
    toPreguntaQuien

  PersonaGr* = enum
    pgNinguna
    pgUno
    pgDos
    pgTres

  NumeroGr* = enum
    ngNoAplica
    ngSingular
    ngPlural

  TiempoGr* = enum
    tgDesconocido
    tgInfinitivo
    tgPresente
    tgPreterito
    tgImperfecto
    tgFuturo
    tgFuturoPerifrastico
    tgProspectivoPasado

  EvidenciaSemantica* = enum
    evNoEspecificada
    evObservacionDirecta
    evReportado
    evInferido

  Clusividad* = enum
    clNoAplica
    clInclusivo
    clExclusivo

  CantidadRI* = object
    valor*: int
    texto*: string
    ambigua*: bool

  PosesionRI* = object
    poseedorConcepto*: string
    poseedorForma*: string

  Entidad* = object
    forma*: string
    concepto*: string
    persona*: PersonaGr
    numero*: NumeroGr
    categoria*: string
    clusividad*: Clusividad
    cantidad*: Option[CantidadRI]
    posesion*: Option[PosesionRI]
    alternativas*: seq[string]

  VerboRI* = object
    forma*: string
    infinitivo*: string
    concepto*: string
    tiempo*: TiempoGr
    persona*: PersonaGr
    numero*: NumeroGr
    negado*: bool
    alternativas*: seq[string]

  PasoRI* = object
    fase*: string
    entrada*: string
    salida*: string
    estado*: string

  RepresentacionIntermedia* = object
    tipo*: TipoOracion
    sujeto*: Entidad
    verbo*: VerboRI
    objeto*: Entidad
    interrogativo*: string
    evidencia*: EvidenciaSemantica
    motivosRetencion*: seq[string]
    traza*: seq[PasoRI]

  EstadoCandidato* = enum
    ceValido
    ceError
    ceRetendido

  Candidato* = object
    idioma*: string
    texto*: string
    estado*: EstadoCandidato
    motivo*: string
    reglasUsadas*: seq[string]
    traza*: seq[string]

proc entidadVacia*(): Entidad =
  Entidad(
    forma: "",
    concepto: "",
    persona: pgNinguna,
    numero: ngNoAplica,
    categoria: "",
    clusividad: clNoAplica,
    cantidad: none(CantidadRI),
    posesion: none(PosesionRI),
    alternativas: @[]
  )

proc verboVacio*(): VerboRI =
  VerboRI(
    forma: "",
    infinitivo: "",
    concepto: "",
    tiempo: tgDesconocido,
    persona: pgNinguna,
    numero: ngNoAplica,
    negado: false,
    alternativas: @[]
  )

proc riVacia*(): RepresentacionIntermedia =
  RepresentacionIntermedia(
    tipo: toAfirmacion,
    sujeto: entidadVacia(),
    verbo: verboVacio(),
    objeto: entidadVacia(),
    interrogativo: "",
    evidencia: evNoEspecificada,
    motivosRetencion: @[],
    traza: @[]
  )

proc registrarPaso*(ri: var RepresentacionIntermedia, fase, entrada, salida, estado: string) =
  ri.traza.add(PasoRI(
    fase: fase,
    entrada: entrada,
    salida: salida,
    estado: estado
  ))

proc describirEntidad(e: Entidad): string =
  if e.concepto.len == 0 and e.forma.len == 0:
    return "ninguno"
  var partes = @[e.concepto & "(" & e.forma & "," & $e.numero & ")"]
  if e.cantidad.isSome:
    partes.add("cant=" & $e.cantidad.get().valor)
  if e.posesion.isSome:
    partes.add("pos=" & e.posesion.get().poseedorConcepto)
  if e.clusividad != clNoAplica:
    partes.add("clus=" & $e.clusividad)
  result = partes.join(";")

proc serializarRI*(ri: RepresentacionIntermedia): string =
  var partes = @[
    "tipo=" & $ri.tipo,
    "sujeto=" & describirEntidad(ri.sujeto),
    "verbo=" & ri.verbo.concepto & "/" & $ri.verbo.tiempo &
      (if ri.verbo.negado: "/neg" else: ""),
    "objeto=" & describirEntidad(ri.objeto),
    "evidencia=" & $ri.evidencia
  ]
  if ri.interrogativo.len > 0:
    partes.add("interrogativo=" & ri.interrogativo)
  if ri.motivosRetencion.len > 0:
    partes.add("retencion=" & ri.motivosRetencion.join("|"))
  result = partes.join(" | ")
