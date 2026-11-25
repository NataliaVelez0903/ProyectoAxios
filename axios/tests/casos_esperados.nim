type
  CasoEsperado* = object
    id*: int
    entrada*: string
    idioma*: string
    esperado*: string
    evidencial*: string

const casos*: array[15, CasoEsperado] = [
  CasoEsperado(id: 1, entrada: "Yo quiero agua.", idioma: "kethari", esperado: "an dahl thal", evidencial: ""),
  CasoEsperado(id: 2, entrada: "Tú quieres agua.", idioma: "kethari", esperado: "ul dahl thal", evidencial: ""),
  CasoEsperado(id: 3, entrada: "Nosotros queremos paz.", idioma: "kethari", esperado: "anul parn thal", evidencial: ""),
  CasoEsperado(id: 4, entrada: "Nosotros fuimos al hogar.", idioma: "kethari", esperado: "anir hosk vinok", evidencial: ""),
  CasoEsperado(id: 5, entrada: "No vemos naves.", idioma: "kethari", esperado: "anul kum nukor", evidencial: ""),
  CasoEsperado(id: 6, entrada: "¿Quieres quince ciclos?", idioma: "kethari", esperado: "¿ul ra-sel lunesh thal ka?", evidencial: ""),
  CasoEsperado(id: 7, entrada: "Llegarán quince naves.", idioma: "kethari", esperado: "ra-sel kumesh vinime", evidencial: ""),
  CasoEsperado(id: 8, entrada: "¿Cuándo querrán quince ciclos?", idioma: "kethari", esperado: "¿kom iresh ra-sel lunesh thalime ka?", evidencial: ""),
  CasoEsperado(id: 9, entrada: "Yo quiero agua.", idioma: "ozh", esperado: "lom mar ʔen naʔ", evidencial: ""),
  CasoEsperado(id: 10, entrada: "Tú quieres agua.", idioma: "ozh", esperado: "lom mar sha naʔ", evidencial: ""),
  CasoEsperado(id: 11, entrada: "Nosotros queremos paz.", idioma: "ozh", esperado: "lom mar ʔenka ilu", evidencial: ""),
  CasoEsperado(id: 12, entrada: "¿Quieres quince ciclos?", idioma: "ozh", esperado: "ʔalom mar sha ois-ulo drüm", evidencial: ""),
  CasoEsperado(id: 13, entrada: "Llegarán quince naves.", idioma: "ozh", esperado: "venu sur tho ois-ulo gor", evidencial: "tho"),
  CasoEsperado(id: 14, entrada: "Vimos quince naves.", idioma: "ozh", esperado: "ʔoka ʔim zi ʔenka ois-ulo gor", evidencial: "zi"),
  CasoEsperado(id: 15, entrada: "Esperamos seis ciclos.", idioma: "ozh", esperado: "bo mar ʔenka sab drüm", evidencial: "mar")
]
