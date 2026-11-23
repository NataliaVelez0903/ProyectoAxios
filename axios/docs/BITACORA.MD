# Bitácora de decisiones

## D001 — Numeración de Kethari

**Fecha:** 2026-11-22
**Responsables:** Natalia Velez Orjuela

### Problema
El manual solo proporciona dígitos de cero a cinco,
pero necesitamos representar cantidades mayores.

### Alternativas
1. Interpretar que es decimal y faltan cuatro dígitos.
2. Interpretar que utiliza base seis.

### Decisión
Usar base seis para Kethari.

### Justificación
La señal “ra-sel” representa quince:
2 × 6 + 3 = 15.

La señal “ti-vo” representa seis:
1 × 6 + 0 = 6.

### Prueba
Comprobar que el conversor genera:
- 6 → ti-vo
- 15 → ra-sel

Comprobar también la conversión inversa.

### Estado y resultado
Pendiente: el conversor todavía no está implementado.