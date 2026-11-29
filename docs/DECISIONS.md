# DECISIONS — Registro de decisiones (ADR)

Estados: `PROPUESTA` (requiere aprobación humana) · `APROBADA` · `RECHAZADA` · `SUPERADA`.
Solo el humano cambia `PROPUESTA` → `APROBADA/RECHAZADA`.

## ADR-001 — Adopción de Nexus AI
- Estado: APROBADA
- Fecha: 2026-11-15
- Contexto: operar el repo con agentes autónomos con revisión humana obligatoria.
- Decisión: agentes trabajan en ramas `claude/*` y entregan PRs en borrador; `main` protegida.
- Consecuencias: ningún cambio llega a producción sin merge humano.

## ADR-004 — Selector de imagen para el logo del entrenador (T-004)
- Estado: PROPUESTA
- Fecha: 2026-11-29
- Contexto: T-004 pide un "logo opcional" en la marca del informe semanal. El proyecto no tiene ningún paquete para elegir archivos o imágenes (`image_picker`, `file_picker`), y Flutter no trae uno incluido. Sin eso, el entrenador no puede cargar su propio logo.
- Propuesta: agregar `image_picker` (gratuito, mantenido por el equipo de Flutter, soporta Android/iOS/web). El logo se guarda redimensionado (máx. 512 px, < 200 KB) como base64 en `shared_preferences`, solo en el dispositivo. Sin Firestore, sin Storage, sin costo.
- Alternativa sin dependencia (la que se implementa mientras tanto): logo "Ninguno" o "Logo de la app" (`assets/logo/logo.png`). El modelo `ReportBrand` y el PDF ya aceptan bytes de logo personalizado, así que aprobar esto solo agrega el botón "Subir logo".
- Fuera de alcance (serían decisiones críticas aparte): guardar la marca en Firestore para sincronizarla entre dispositivos y compartir el informe con un enlace público.
- Consecuencias: +1 dependencia; permisos de galería en iOS (`NSPhotoLibraryUsageDescription` en Info.plist).
