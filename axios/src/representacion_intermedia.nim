import std/options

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
    evObservacionDirecta   # Ozh: zi
    evReportado            # Ozh: mar
    evInferido             # Ozh: tho

  CantidadRI* = object
    valor*: int
    texto*: string
    ambigua*: bool

  PosesionRI* = object
    poseedorConcepto*: string   # ej. "yo", "tu_usted", "nosotros"
    poseedorForma*: string

  Entidad* = object
    forma*: string
    concepto*: string
    persona*: PersonaGr
    numero*: NumeroGr
    categoria*: string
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