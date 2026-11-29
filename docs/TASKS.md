# TASKS — Cola de trabajo

Estados: `PENDIENTE` → `EN_CURSO` → `EN_REVISION` → `HECHA` · también `BLOQUEADA (motivo)`.
Prioridad: P0 (urgente) · P1 · P2. Solo el humano mueve tareas a `HECHA` (al hacer merge).

| ID | Prioridad | Estado | Título | Rama | Checkpoint / Notas | PR | Valor (CLP) |
|----|-----------|--------|--------|------|--------------------|----|-------------|
| T-001 | P1 | HECHO | Completar ARCHITECTURE.md inspeccionando el código real | claude/T-001-architecture-valoracion | Solo docs; sin tests (flutter no disponible en sesión); QA automático en PR | https://github.com/healthandfitness2022lv-afk/entrenamiento_app/pull/6 | $20.450.000 (incl. inicial) |
| T-002 | P2 | PENDIENTE | Diagnóstico de calidad: análisis estático y tests, registrar fallos como tareas | — | — | — | por estimar |
| T-003 | P2 | PENDIENTE | Análisis comercial (sales): cliente objetivo, propuesta de valor, precios y 3 mejoras prioritarias | — | — | — | por estimar |
| T-004 | P1 | EN_REVISION | Informe semanal con marca del entrenador, compartible por WhatsApp | claude/T-004-informe-semanal-marca | 2026-11-29: diseño e implementación listos (7 archivos lib + 3 tests). Logo propio requiere image_picker → ADR-004 PROPUESTA; v1 con logo Ninguno/App. QA estático APROBADO (sin Flutter en sesión: verificar analyze/test en CI de PR #10); probar a mano "Compartir imagen" (Printing.raster) en Android/web | https://github.com/healthandfitness2022lv-afk/entrenamiento_app/pull/13 | $700.000 |
## Detalle de tareas

### T-001 — Completar ARCHITECTURE.md
- Objetivo: describir stack, módulos, flujo de datos, cómo testear. Rellenar "Comandos del proyecto" en CLAUDE.md.
- Criterio de aceptación: documentos reflejan el código; **docs/VALORACION.md con la valoración inicial de todos los módulos existentes** (horas × $25.000 CLP/h y referencia de mercado); PR en borrador abierto.
- Presupuesto: 40 turnos.

### T-002 — Diagnóstico de calidad
- Objetivo: ejecutar análisis estático y tests del stack; por cada problema relevante crear una tarea nueva (P1/P2). No corregir aún.
- Criterio de aceptación: informe en el PR con salida real de los comandos.
- Presupuesto: 30 turnos.

### T-003 — Análisis comercial
- Responsable: subagente `sales` (requiere T-001 hecha para conocer la app).
- Objetivo: crear docs/SALES.md (segmento, propuesta de valor, competidores con precios, planes sugeridos) y sección "Visión comercial" en ROADMAP.md; proponer 3 mejoras como tareas nuevas.
- Criterio de aceptación: PR con docs/SALES.md y tareas nuevas en TASKS.md.
- Presupuesto: 30 turnos.

### T-004 — Informe semanal con marca del entrenador, compartible por WhatsApp
- Objetivo: el coach genera en un toque un informe semanal por alumno (carga, volumen, RM destacados, fatiga por músculo, adherencia) con su nombre/logo/color, exportable a PDF e imagen vía `share_plus`. Reutiliza `athlete_report_service`, `training_period_report_service` y el export de stories.
- Criterio de aceptación: pantalla de configuración de marca (nombre, color, logo opcional) guardada localmente (`shared_preferences`); informe PDF/imagen con esa marca; tests de la composición de datos del informe (servicio puro); `flutter analyze` y `flutter test` en verde. Si se quiere guardar la marca en Firestore o compartir por enlace público, es cambio de esquema/reglas: proponer en DECISIONS.md (decisión crítica), no implementar.
- Presupuesto: 30 turnos.

