#set document(title: "Guion técnico · Agente de riesgos de GESTITEL", author: "Grupo 1")
#set page(paper: "a4", margin: (x: 54pt, top: 48pt, bottom: 54pt),
  footer: context [
    #set text(size: 8.5pt, fill: rgb("#455e67"))
    #line(length: 100%, stroke: rgb("#c5d7d0"))
    #grid(columns: (1fr, auto), [Grupo 1 · Guion de exposición técnica], counter(page).display())
  ])
#set text(font: "Noto Sans", size: 10.75pt, lang: "es", fill: rgb("#14252e"))
#set par(leading: 0.64em, spacing: 0.82em)
#set list(indent: 9pt, body-indent: 7pt, spacing: 5pt)
#show heading.where(level: 1): set text(size: 22pt, weight: "bold")
#show heading.where(level: 2): set text(size: 13.5pt, weight: "bold", fill: rgb("#14655b"))

#let section(time, title, screen, script) = [
  == #time · #title
  *En pantalla.* #screen

  #script
]
#let handoff(body) = [
  #block(width: 100%, fill: rgb("#ebf4ef"), inset: 10pt, radius: 4pt)[*Transición.* #body]
]

= Exposición técnica de 15 minutos

*Agente de riesgos de GESTITEL · Grupo 1 · Cuatro integrantes*

La exposición cubre arquitectura, ejecución, datos, validaciones, anexos del sistema y verificación. Los quince minutos se distribuyen en cuatro bloques de 3 minutos y 45 segundos, con sus transiciones incluidas. Las preguntas del anexo son material de respaldo si el ingeniero interrumpe o abre un espacio de preguntas.

#table(columns: (0.75fr, 1.5fr, 3fr), inset: 8pt, stroke: rgb("#c5d7d0"),
  table.header([Tiempo], [Integrante], [Qué debe quedar demostrado]),
  [00:00–03:45], [1 · Arquitectura], [Cómo entra un caso y cómo se ejecuta y persiste la tarea.],
  [03:45–07:30], [2 · Motor y RAG], [Qué decide el modelo, qué valida Python y cómo se recupera una cita.],
  [07:30–11:15], [3 · Valoración y demo], [Cómo se justifica y reproduce un puntaje con la matriz activa.],
  [11:15–15:00], [4 · Verificación, anexos y cierre], [Seguimiento, publicación, qué anexos de auditoría/GESTITEL se usan y límites.],
)

== Preparación de pantalla

- Abran la presentación y la aplicación local. Confirmen que Antigravity CLI (`agy`) está disponible y autenticado en el equipo (o Codex/Groq si eligieron otro proveedor) y que el equipo que hará la demostración tiene credenciales de lectura de GESTITEL.
- En el editor, dejen abiertas las funciones `start_agent_run`, `available_tools`, `calculate` y `confirm`. Usen el buscador del editor para saltar directamente a la función.
- Ensayen con *Usar caso EC2* y dejen disponible una evaluación de respaldo en el historial. Identifíquenla en voz alta como una ejecución previa del caso ficticio. Comprueben que corresponde a la versión actual y que sus citas se pueden abrir.
- Eviten mostrar `.env`, tokens, expedientes o registros con datos personales. Durante la exposición abran únicamente el resultado del caso ficticio previsto.

== Ritmo de la demostración

En el primer bloque, lancen una sola evaluación en segundo plano si el ensayo confirmó el caso. Al minuto 08:40, muestren el resultado disponible. Si sigue en curso o falla, abran la evaluación de respaldo. El archivo `caso_respaldo_20min.pdf` ya incluye una evaluación hecha con Codex y datos simulados, con P=2, I=2 y banda Media. Su activo ACT-FICTICIO pertenece a ese ejemplo. También pueden usar las láminas 7 y 9. La demo termina en revisión local.

#pagebreak()
= Integrante 1 · Arquitectura y alcance

#section([00:00–01:00], [Abrir con el problema], [Lámina 1 y formulario local.], [
  «Una deficiencia reporta, por ejemplo, que una restauración podría reintroducir correos estudiantiles ya rectificados. Para convertirla en propuesta de riesgo debemos vincularla a un activo, explicar qué puede pasar, justificar el puntaje y definir una prueba de eficacia.

  »En la demo usaremos el caso ficticio EC2-DEMO de contacto estudiantil. Fíjense en el código del activo y en el impacto para el titular».

  *Acción en pantalla.* Selecciona el caso EC2 y lanza la evaluación en segundo plano. Cambia a la lámina 2 mientras corre.
])

#section([01:00–02:25], [Recorrer la arquitectura], [Lámina 2 y `web_app.py` en `start_agent_run`.], [
  «El navegador envía un POST JSON a Flask, que valida tarea, tamaño del objetivo y configuración. `RunStore` devuelve HTTP 202 con un ID y ejecuta el flujo en un hilo, admitiendo hasta dos tareas concurrentes en memoria.

  »JavaScript consulta el estado para mostrar la traza incremental; al finalizar, resultado o error se persisten en SQLite para reabrirlos desde el historial».
])

#section([02:25–03:45], [Delimitar el contrato], [Lámina 3 y el esquema en `/api/risks/contract`.], [
  «El contrato 1.4 recibe el objetivo y, opcionalmente, una deficiencia con ID estable, descripción e IDs de activo o ficha. Al cerrar el escenario verificamos que el activo citado exista en los registros consultados.

  »GESTITEL aporta activos, procesos, matriz y controles con lectura paginada de hasta seis consultas y diez filas por página; ISO se consulta en un corpus local separado».
])

#handoff([«Ya vimos cómo entra el caso. Ahora veremos cómo decide el agente qué herramienta usar y cómo conserva las fuentes».])

#pagebreak()
= Integrante 2 · Motor, proveedor y RAG

#section([03:45–05:05], [Explicar el ciclo de decisión], [Lámina 4 y `available_tools()`.], [
  «Al inicio solo está habilitada `cargar_skill` con `gestion_riesgos.md`, que fija el procedimiento basado en ISO 27701:2025 y la documentación técnica de GESTITEL.

  »Luego preparamos activos, procesos y matriz. Pydantic valida cada argumento y la fase habilita las herramientas permitidas: sin matriz compatible no se calcula, y tras calcular solo se puede finalizar o declarar evidencia insuficiente».
])

#section([05:05–06:20], [Abrir el adaptador], [Lámina 5 y `antigravity_provider.py`.], [
  «Por defecto usamos Antigravity CLI (`agy`) con la sesión local autenticada, sin API key (y mantenemos `codex_provider.py` y Groq seleccionables vía `RISK_AI_PROVIDER`). El adaptador pide salida JSON estricta con `--json-schema`, restringiendo nombre de herramienta y argumentos validados en Python, con `gemini-4-hydrogen-low` por defecto.

  »Cada llamada corre con `--sandbox`, `--disable-slash-commands`, directorio temporal y variables de entorno aisladas, sin exponer credenciales de GESTITEL».
])

#section([06:20–07:30], [Seguir una cita hasta su página], [Lámina 6 y una cita ISO recuperada en el respaldo.], [
  «Para normativa partimos del PDF con OCR de ISO/IEC 27701:2025. `pypdf` extrae texto por página en fragmentos de 800 caracteres con solape de 150, indexados con TF-IDF o BM25 local.

  »Cada cita conserva archivo, ID y página PDF para contrastarla con el original, separando la procedencia normativa de la evidencia operativa de GESTITEL».
])

#handoff([«La norma guía el proceso. Ahora veremos cómo se calcula el puntaje con la matriz activa y qué arroja la demo».])

#pagebreak()
= Integrante 3 · Valoración y demostración

#section([07:30–08:40], [Reproducir un cálculo], [Lámina 7 y `calculate()` en `risk.py`.], [
  «La matriz activa de GESTITEL aporta escalas y bandas. En la consulta de referencia es el registro 2, matriz 4×4 de puntaje 1 a 16 sin solapamientos.

  »En el ejemplo didáctico, probabilidad 2 (baja) por impacto 2 (menor) da 4, banda Media (4–7). Python multiplica y asigna la banda; la justificación es revisable. El Anexo 02, pág. 16, documenta `P×I` y el Anexo 04, pág. 10, la severidad por bandas».
])

#section([08:40–10:20], [Demostrar trazabilidad], [Resultado del caso EC2 y lámina 8 como mapa.], [
  *08:40–09:05.* Abre la traza: muestra la carga de la guía y la recuperación de contexto (o aclara si se abre el respaldo del ensayo).

  *09:05–09:40.* Sigue el escenario: tratamiento simulado, reversión de rectificación y consecuencia en el titular. Verifica el ID del activo y muestra A.1.3.7 y B.1.3.7 (págs. PDF 22 y 33) en el informe o en el respaldo.

  *09:40–10:05.* Abre «Justificación y privacidad» y «Matriz, fuentes y alcance» y explica en una frase P, I y la banda aplicada.

  *10:05–10:20.* Señala el plan de monitoreo o, si faltaron datos, la información pendiente.
])

#section([10:20–11:15], [Pasar del escenario al tratamiento], [Lámina 9.], [
  «Restaurar una copia antigua puede devolver correos ya rectificados a su valor previo, afectando la integridad: el titular pierde avisos o un tercero recibe mensajes ajenos.

  »El tratamiento propone restaurar en un entorno aislado, reaplicar rectificaciones y conciliar cambios antes de reabrir, exigiendo cero rectificaciones revertidas conforme a la orientación B.1.3.7 de ISO 27701».
])

#handoff([«Ya tenemos escenario, puntaje y tratamiento. Ahora veremos seguimiento, publicación, los anexos del grupo de auditoría que sustentan el sistema y los límites».])

#pagebreak()
= Integrante 4 · Verificación, anexos y cierre

#section([11:15–12:20], [Interpretar el seguimiento], [Lámina 10 y, si está disponible, historial local.], [
  «El seguimiento consulta evaluaciones en GESTITEL separando fecha de verificación, eficacia y período. En la lectura de referencia del 10 de diciembre de 2026 sobre 27 evaluaciones, 23 tenían fecha vacía y 4 eran de 2025: una fecha vacía exige verificar soporte antes de dar por eficaz un control.

  »Todo resultado y traza queda en SQLite; cada revisión local agrega fecha, decisión y huella SHA-256 sin alterar el informe original, exportable a PDF y JSON».
])

#section([12:20–13:40], [Publicación y anexos utilizados], [Lámina 11, `confirm()` en `publication.py` y carpeta `profesor/`.], [
  «Para publicar en GESTITEL se genera una vista previa con huella y se exige confirmación explícita. `confirm()` verifica vigencia, que no hayan cambiado matriz o activo en GESTITEL, reserva el envío en SQLite y relee el registro remoto; en la demo no confirmamos envíos reales.

  »Respecto a los *anexos del grupo de auditoría/GESTITEL* en `profesor/`: en código usamos directamente el *Anexo 02* (Diccionario de datos, pág. 16, fórmula `P×I` y snapshots de matriz) y el *Anexo 04* (Procedimientos SQL, pág. 10, redondeo y severidad por bandas), declarados en `risk.py` y la skill. El *Anexo 05* (Políticas de acceso y seguridad) sustenta nuestras reglas de privacidad: bitácora sin datos personales (pág. 14) y control de datos enviados a proveedores externos (pág. 16). Los *Anexos 01* (ER), *03* (esquema e índices) y *06* (despliegue) son solo contexto técnico de diseño y no se consultan en ejecución. En el RAG normativo usamos los *Anexos A y B* de ISO/IEC 27701:2025 (págs. 21–56); los anexos informativos C–F no amplían requisitos».
])

#section([13:40–15:00], [Cerrar con verificación y límites], [Lámina 12.], [
  «Cerramos con tres comprobaciones: primero, la suite de pruebas valida activos, referencias, proveedores y escalas; segundo, verificamos el flujo con Antigravity CLI (`agy`) y el respaldo sintético generado con Codex, junto con la exportación PDF; tercero, la integridad del PDF OCR de ISO 27701:2025.

  »Sus límites están explícitos: lecturas paginadas, fichas documentales sin descarga de adjuntos, posible revisión manual del OCR y riesgo residual pendiente hasta comprobar eficacia en campo. Cada propuesta puede auditarse dato por dato desde el activo y los anexos hasta el cálculo final».
])

#handoff([Termina la última frase al minuto 15:00. Deja la lámina 13 para preguntas técnicas o consulta de anexos.])

#pagebreak()
= Respuestas de respaldo

== ¿Qué hace que sea un agente?

Selecciona la próxima herramienta a partir de los resultados previos. El conjunto de herramientas cambia con la fase y el servidor conserva la validación de argumentos y evidencia.

== ¿Qué se puede reproducir?

Con los mismos valores P e I y las mismas bandas, Python vuelve a obtener el mismo puntaje y severidad. La selección de P e I depende de evidencia y supuestos. El informe guarda esos valores y la versión de la matriz.

== ¿Qué anexos de auditoría y GESTITEL usa el agente?

En ejecución (`risk.py` y `gestion_riesgos.md`), referencia el *Anexo 02* (pág. 16, `P×I`) y el *Anexo 04* (pág. 10, severidad por bandas). Como criterio de seguridad sigue el *Anexo 05* (págs. 14 y 16, no exponer datos personales en bitácoras ni enviar datos reales sin control). Los *Anexos 01, 03 y 06* se usaron solo como referencia de arquitectura e integración y no están indexados. De *ISO/IEC 27701:2025* consulta *Anexo A y B* (págs. 21–56).

== ¿Por qué este caso es PIMS?

El caso identifica un tratamiento de datos personales, una rectificación previa y un perjuicio para el titular. La restauración es el punto de falla. El requisito de la demo es comprobar que todas las rectificaciones sigan aplicadas tras recuperar el servicio. La referencia normativa es ISO/IEC 27701:2025, A.1.3.7 y B.1.3.7.

== ¿Qué pasa si se cita un activo inventado o falta la matriz?

Python rechaza un escenario cuyo activo no coincide con una referencia recuperada. Sin matriz compatible se puede finalizar con evidencia insuficiente o con un escenario sin puntuación, indicando qué falta.

== ¿Los archivos subidos se indexan automáticamente?

El conector consulta fichas y metadatos de documentos. La recuperación normativa del agente usa la copia local de ISO/IEC 27701:2025 con OCR. Una ficha no prueba el contenido de su adjunto ni la aplicación de un control.

== ¿Qué pasaría si dos personas confirman a la vez?

La reserva transaccional verifica el estado antes de escribir. El flujo verifica por lectura la escritura remota y contempla conciliación si la respuesta es incierta. La aplicación actual corre en un servidor local individual.

== ¿Dónde se prueba?

- Suite local: `python -m unittest discover -s tests`.
- Integridad ISO: `python scripts/verificar_iso_27701.py`.
- Ensayo de EC2 con la cuenta configurada: `python scripts/ensayo_ec2.py`.
- Contrato JSON: `GET /api/risks/contract`.

== Si deben recuperar tiempo

Conserven el contrato, una justificación P×I, los anexos 02/04/05 y el enlace de evidencia. Resuman TF-IDF o la vista previa si una interrupción deja menos tiempo. Mantengan el límite de 3 minutos y 45 segundos por integrante.
