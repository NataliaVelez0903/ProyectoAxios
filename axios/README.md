# Proyecto Axios

Proyecto de Procesadores de Lenguaje desarrollado en Nim.

## Estado actual

El programa se conecta a SQLite, registra preguntas y normaliza
mayúsculas, espacios y signos mediante reglas versionadas.
Conserva las tildes en el texto analizado y genera una clave de
búsqueda sin acentos, manteniendo la ñ.

## Ejecucion

## Base de datos SQLite

Los scripts de creación y los datos iniciales están en BD.

Para crear la base, abre una terminal en axios/BD y ejecuta:

```sh
sqlite3 BaseAxios.db
```

Dentro de la consola SQLite:

```text
.read inicializar.sql
```

Este procedimiento requiere una base nueva. No debe repetirse
sobre una base ya cargada.

Los archivos deben conservarse en UTF-8. La carga del manual
utiliza readfile(), disponible en la consola SQLite.

Para verificar la base:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

La primera consulta debe devolver ok; la segunda, ninguna fila.

La base inicial contiene 15 tablas, 104 entradas léxicas,
16 dígitos y 32 reglas.

Incluye almacenamiento para fuentes, versiones, preguntas,
correcciones, traducciones, trazas y cargas.

Quedan pendientes la integración con Nim, las reglas específicas
del español y la resolución de las ambigüedades del manual.     