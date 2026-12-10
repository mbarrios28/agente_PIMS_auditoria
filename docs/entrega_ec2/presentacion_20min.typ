#let ink = rgb("#14252e")
#let quiet = rgb("#455e67")
#let teal = rgb("#14655b")
#let pale = rgb("#ebf4ef")
#let rule = rgb("#c5d7d0")
#let paper = rgb("#f7faf8")

#set document(title: "Agente de riesgos de GESTITEL", author: "Grupo 1")
#set page(width: 13.333in, height: 7.5in, fill: paper,
  margin: (x: 44pt, top: 36pt, bottom: 40pt))
#set text(font: "Noto Sans", size: 22pt, fill: ink, lang: "es")
#set par(leading: 0.56em, spacing: 0.64em)
#set list(indent: 12pt, body-indent: 9pt, spacing: 11pt)

#let mono(body) = text(font: "DejaVu Sans Mono", size: 0.76em, body)
#let muted(body) = text(fill: quiet, body)
#let heading(body) = text(size: 24pt, weight: "bold", body)
#let note(body) = block(width: 100%, fill: pale, inset: (x: 15pt, y: 10pt), radius: 5pt,
  text(size: 18pt, fill: teal, weight: "medium", body))
#let rail(title, body) = block(width: 100%)[
  #heading(title)
  #v(6pt)
  #body
]
#let columns(a, b, left: 1fr, right: 1fr) = grid(columns: (left, right), gutter: 25pt, a, b)
#let node(title, detail) = block(width: 100%, inset: (x: 12pt, y: 11pt), fill: pale, radius: 5pt)[
  #text(fill: teal, weight: "bold", size: 19pt, title)
  #linebreak()
  #text(size: 15pt, detail)
]
#let arrow = align(center + horizon, text(size: 24pt, fill: teal, [→]))
#let slide(title, presenter, pace, evidence, body) = {
  page(footer: context [
    #set text(size: 9.5pt, fill: quiet)
    #line(length: 100%, stroke: rule)
    #grid(columns: (1fr, auto), gutter: 12pt, evidence, counter(page).display())
  ])[
    #grid(columns: (1fr, auto), gutter: 12pt,
      text(size: 13pt, fill: teal, weight: "bold", presenter),
      text(size: 13pt, fill: quiet, pace))
    #v(12pt)
    #text(size: 36pt, weight: "bold", tracking: -0.45pt, title)
    #v(12pt)
    #body
  ]
}

#slide([Agente de riesgos de GESTITEL], [Integrante 1 · Arquitectura], [00:00–01:00], [
  Grupo 1 · `README.md` · `docs/agente_riesgos.md`
])[
  #text(size: 28pt, weight: "medium", fill: teal, [De una deficiencia a una propuesta verificable])
  #v(14pt)
  #columns(
    rail([Entrada], [Objetivo de revisión y, cuando existe, una deficiencia con ID y activo asociado.]),
    rail([Salida], [Escenario, evidencias, valoración, tratamiento y plan de monitoreo.])
  )
  #v(24pt)
  #note([Pregunta que guía la exposición: ¿cómo podemos rastrear una propuesta hasta los datos que la sustentan?])
]

#slide([Arquitectura y contrato HTTP], [Integrante 1 · Arquitectura], [01:00–02:25], [
  `web_app.py` · `src/priv_audit/jobs.py` · `web/static/app.js`
])[
  #grid(columns: (1fr, 27pt, 1fr, 27pt, 1fr, 27pt, 1fr),
    node([Navegador], [HTML, CSS y JavaScript]), arrow,
    node([Flask], [Valida la entrada]), arrow,
    node([RunStore], [UUID + hilo]), arrow,
    node([RiskAgent], [Decide y ejecuta el flujo]))
  #v(14pt)
  #columns(
    rail([Inicio y seguimiento], [
      #mono([POST /api/agent/runs]) devuelve #mono([202]) y un ID.
      El navegador consulta #mono([GET /api/agent/runs/<id>]).
    ]),
    rail([Estado y persistencia], [
      Hasta dos tareas concurrentes. La ejecución activa vive en memoria.
      SQLite conserva el resultado o el error al finalizar.
    ])
  )
  #v(13pt)
  #note([La interfaz muestra eventos de ejecución y puede recuperar el informe desde el historial.])
]

#slide([Entradas, fuentes y límites], [Integrante 1 · Arquitectura], [02:25–03:45], [
  `RiskInput` · `GestitelClient.read()` · `GET /api/risks/contract` (v1.4)
])[
  #columns(
    rail([Contrato de entrada], [
      - Objetivo delimita el caso.
      - Deficiencia opcional con ID, descripción, activo y fichas documentales.
      - El caso se contrasta con el activo recuperado.
    ]),
    rail([Fuentes durante la evaluación], [
      - GESTITEL aporta registros y matriz.
      - ISO 27701:2025 aporta referencias recuperadas por página.
      - La consulta documental usa metadatos de fichas.
    ])
  )
  #v(11pt)
  #text(size: 15pt, weight: "bold", [Solicitud ilustrativa])
  #linebreak()
  #mono([`{"objetivo":"Revisar rectificaciones tras restaurar","riesgos":{"fuente":"gestitel"}}`])
  #v(11pt)
  #note([La recepción de deficiencias está implementada en la API local. La conexión con el agente de alta dirección se coordina por separado.])
]

#slide([Ciclo de herramientas del agente], [Integrante 2 · Motor y RAG], [03:45–05:05], [
  `agent.py` · `available_tools()` · `skills/gestion_riesgos.md` · `risk.py`
])[
  #grid(columns: (1fr, 27pt, 1fr, 27pt, 1fr, 27pt, 1fr),
    node([Cargar guía], [Procedimiento interno]), arrow,
    node([Preparar contexto], [Activos, procesos, matriz]), arrow,
    node([Consultar y valorar], [Evidencia, ISO, cálculo]), arrow,
    node([Finalizar], [Propuesta o abstención]))
  #v(17pt)
  #columns(
    rail([El modelo propone], [Elige una herramienta y devuelve sus argumentos en JSON. Usa el resultado para decidir el paso siguiente.]),
    rail([Python controla], [Pydantic valida argumentos. La fase determina las herramientas permitidas. La matriz habilita el cálculo.])
  )
  #v(13pt)
  #note([El ciclo avanza hasta un resultado válido o un bloqueo. Admite hasta seis consultas operativas.])
]

#slide([Adaptador de Antigravity CLI], [Integrante 2 · Motor y RAG], [05:05–06:20], [
  `providers.py` · `antigravity_provider.py` · `codex_provider.py` · `RiskAgent.run()`
])[
  #columns(
    rail([Contrato con el modelo], [
      - #mono([agy -p --output-format json]) usa la sesión local sin API key.
      - #mono([--json-schema]) restringe herramienta permitida y argumentos JSON.
      - Python reconstruye la llamada y aplica las validaciones.
    ]),
    rail([Controles de ejecución], [
      - Directorio temporal y #mono([--sandbox]) / #mono([--disable-slash-commands]).
      - Variables de entorno aisladas (sin credenciales de GESTITEL ni claves API).
      - Alternativas disponibles: #mono([codex]) y #mono([groq]) vía #mono([RISK_AI_PROVIDER]).
    ])
  )
  #v(16pt)
  #note([Por defecto usa ANTIGRAVITY_MODEL=gemini-4-hydrogen-low y la cuota de la sesión local.])
]

#slide([RAG con trazabilidad por página], [Integrante 2 · Motor y RAG], [06:20–07:30], [
  `rag_loader.py` · `rag_retriever.py` · `ISOS/ISO-IEC-27701-2025-OCR.pdf`
])[
  #grid(columns: (1fr, 27pt, 1fr, 27pt, 1fr, 27pt, 1fr),
    node([PDF con OCR], [ISO 27701:2025]), arrow,
    node([Extracción], [Texto por página con pypdf]), arrow,
    node([Fragmentos], [800 caracteres + solape de 150]), arrow,
    node([Recuperación], [TF-IDF o BM25 local]))
  #v(16pt)
  #columns(
    rail([Referencia verificable], [Cada cita conserva archivo, página PDF e ID. Los textos recuperados se manejan como datos.]),
    rail([Qué aporta la norma], [Criterios para evaluar y tratar riesgos de privacidad y orientación sobre controles. El OCR se coteja para citas exactas.])
  )
  #v(13pt)
  #note([La recuperación normativa y las lecturas de registros operativos tienen procedencias distintas en la salida.])
]

#slide([Cálculo reproducible con la matriz activa], [Integrante 3 · Valoración y demo], [07:30–08:40], [
  `risk.py` · `/api/evaluation-matrices/` · Anexo 02, p. 16 · Anexo 04, p. 10
])[
  #columns(
    rail([Ejemplo didáctico], [
      #text(size: 32pt, weight: "bold", fill: teal, [2 × 2 = 4])
      #v(4pt)
      P baja si la restauración es ocasional. I menor si el error se detecta y corrige a corto plazo.
      Python calcula y asigna #strong[Medio].
      #v(9pt)
      #muted([Matriz consultada: 4×4, registro 2.])
    ]),
    rail([Bandas de severidad], [
      #table(columns: (1fr, 0.7fr), stroke: (x, y) => (bottom: rule), inset: 7pt,
        table.header([Nivel], [Puntos]),
        [Bajo], [1–3],
        [Medio], [4–7],
        [Alto], [8–11],
        [Crítico], [12–16])
    ])
  )
  #v(13pt)
  #note([Python valida escala, cobertura de bandas y cálculo. Los valores P e I son estimaciones que se justifican con evidencia.])
]

#slide([Demostración: seguir un escenario], [Integrante 3 · Valoración y demo], [08:40–10:20], [
  EC2-DEMO · Tratamiento simulado de correos estudiantiles · ISO 27701:2025, A.1.3.7 y B.1.3.7
])[
  #columns(
    rail([Qué mostrar], [
      - Actividad: guía, consulta de contexto y finalización.
      - Resultado: escenario, evidencia y análisis técnico.
      - Matriz: criterios de P e I, puntaje y banda.
    ]),
    rail([Qué explicar], [
      - Una copia anterior puede revertir la rectificación de un correo.
      - El titular podría dejar de recibir avisos y un tercero podría recibirlos.
      - Verificamos las rectificaciones antes de reabrir el servicio.
    ])
  )
  #v(15pt)
  #note([Si la consulta sigue en curso, usa la lámina siguiente como respaldo y explica el caso didáctico.])
]

#slide([Cómo leer la propuesta], [Integrante 3 · Valoración y demo], [10:20–11:15], [
  Ejemplo didáctico · `RiskItem` · `TechnicalAnalysis` · `MonitoringPlan`
])[
  #columns(
    rail([Escenario], [
      #strong[Tratamiento] · Correos de contacto estudiantil ficticios.
      #linebreak()
      #strong[Cadena causal] · Restaurar una copia anterior recupera datos obsoletos.
      #linebreak()
      #strong[Dimensión CID] · Integridad.
    ]),
    rail([Tratamiento y verificación], [
      #strong[Acción] · Restaurar aislado y reaplicar rectificaciones.
      #linebreak()
      #strong[Evidencia] · Registro de cambios y conciliación.
      #linebreak()
      #strong[Criterio] · Cero rectificaciones revertidas al reabrir.
    ])
  )
  #v(22pt)
  #note([Si la evidencia no permite justificar probabilidad o impacto, el escenario se entrega sin puntuación y señala qué falta.])
]

#slide([Seguimiento, historial y revisión], [Integrante 4 · Verificación, anexos y cierre], [11:15–12:20], [
  `summarize_verification()` · `history.py` · `risk_report.py`
])[
  #columns(
    rail([Lectura operativa de referencia], [
      #text(size: 29pt, weight: "bold", fill: teal, [27] )
      evaluaciones visibles
      #v(7pt)
      - 23 con fecha de verificación vacía.
      - 4 con fecha de 2025.
    ]),
    rail([Trazabilidad local], [
      - SQLite guarda resultado, fuentes y traza.
      - Un evento de revisión conserva la huella SHA-256 del resultado.
      - El PDF y el JSON permiten revisar la evidencia y reproducir el cálculo.
    ])
  )
  #v(13pt)
  #note([Una fecha vacía requiere comprobar el estado y su soporte. La fecha, el resultado de eficacia y el período son campos distintos.])
]

#slide([Confirmación y consistencia del envío], [Integrante 4 · Verificación, anexos y cierre], [12:20–13:40], [
  `publication.py` · `preview()` · `confirm()` · `reconcile()`
])[
  #grid(columns: (1fr, 27pt, 1fr, 27pt, 1fr, 27pt, 1fr),
    node([Vista previa], [Payload y huella]), arrow,
    node([Confirmación], [Decisión humana]), arrow,
    node([Reserva local], [Transacción en SQLite]), arrow,
    node([Verificación], [Lectura del registro remoto]))
  #v(17pt)
  #columns(
    rail([Antes de guardar], [Comprueba que el contexto remoto siga vigente. Una vista previa caducada o modificada exige generar otra.]),
    rail([Si el envío queda incierto], [Concilia por lectura para confirmar el registro antes de intentar otro envío.])
  )
  #v(13pt)
  #note([Durante la exposición se muestra el flujo de aprobación. La demostración termina en revisión local.])
]

#slide([Anexos, verificación y límites], [Integrante 4 · Verificación, anexos y cierre], [13:40–15:00], [
  `profesor/Anexo_02`, `04`, `05` · `tests/` · `docs/integridad_iso_27701.md`
])[
  #columns(
    rail([Anexos usados (`profesor/` e ISO)], [
      - #strong[Anexos 02 (p. 16) y 04 (p. 10)]: fórmula #mono([P×I]) y bandas en #mono([risk.py]).
      - #strong[Anexo 05] (pp. 14, 16): bitácora sin PII y envío acotado al LLM.
      - #strong[Anexos 01, 03, 06]: solo contexto ER/SQL/despliegue.
      - #strong[ISO 27701 Anexos A–B]: controles y guía en RAG.
    ]),
    rail([Verificación y alcance], [
      - 77 pruebas unitarias, flujo con `agy` y respaldo Codex, integridad OCR.
      - Consultas paginadas; las fichas no indexan adjuntos.
      - Riesgo residual pendiente de eficacia.
    ])
  )
  #v(13pt)
  #note([Cierre: cada propuesta puede revisarse desde el activo, los anexos y la norma hasta el cálculo y verificación.])
]

#slide([Referencias para preguntas técnicas], [Anexo · Fuera del tiempo de exposición], [], [
  Referencias del repositorio · Contrato de riesgos v1.4
])[
  #columns(
    rail([Código], [
      - API y tareas: #mono([web_app.py]), #mono([jobs.py]).
      - Agente: #mono([agent.py]), #mono([antigravity_provider.py]), #mono([codex_provider.py]).
      - Matriz y cálculo: #mono([gestitel.py]), #mono([risk.py]).
      - Evidencia y revisión: #mono([history.py]), #mono([risk_report.py]), #mono([publication.py]).
    ]),
    rail([Fuentes], [
      - Guía interna: #mono([skills/gestion_riesgos.md]).
      - Corpus: #mono([ISO-IEC-27701-2025-OCR.pdf]).
      - Matriz activa: GESTITEL, registro 2 al verificar.
      - Método: Anexo 02 p. 16 y Anexo 04 p. 10.
    ])
  )
]
