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

= Exposición técnica de 20 minutos

*Agente de riesgos de GESTITEL · Grupo 1 · Cuatro integrantes*

La exposición cubre arquitectura, ejecución, datos, validaciones y verificación. Los veinte minutos se distribuyen en cuatro bloques de cinco minutos, con sus transiciones incluidas. Las preguntas del anexo son material de respaldo si el ingeniero interrumpe o abre un espacio de preguntas.

#table(columns: (0.75fr, 1.5fr, 3fr), inset: 8pt, stroke: rgb("#c5d7d0"),
  table.header([Tiempo], [Integrante], [Qué debe quedar demostrado]),
  [00:00–05:00], [1 · Arquitectura], [Cómo entra un caso y cómo se ejecuta y persiste la tarea.],
  [05:00–10:00], [2 · Motor y RAG], [Qué decide el modelo, qué valida Python y cómo se recupera una cita.],
  [10:00–15:00], [3 · Valoración y demo], [Cómo se justifica y reproduce un puntaje con la matriz activa.],
  [15:00–20:00], [4 · Verificación y cierre], [Cómo se sigue la eficacia y cómo se verifica una eventual publicación.],
)

== Preparación de pantalla

- Abran la presentación y la aplicación local. Confirmen que Antigravity CLI (`agy`) está disponible y autenticado en el equipo (o Codex/Groq si eligieron otro proveedor) y que el equipo que hará la demostración tiene credenciales de lectura de GESTITEL.
- En el editor, dejen abiertas las funciones `start_agent_run`, `available_tools`, `calculate` y `confirm`. Usen el buscador del editor para saltar directamente a la función.
- Ensayen con *Usar caso EC2* y dejen disponible una evaluación de respaldo en el historial. Identifíquenla en voz alta como una ejecución previa del caso ficticio. Comprueben que corresponde a la versión actual y que sus citas se pueden abrir.
- Eviten mostrar `.env`, tokens, expedientes o registros con datos personales. Durante la exposición abran únicamente el resultado del caso ficticio previsto.

== Ritmo de la demostración

En el primer bloque, lancen una sola evaluación en segundo plano si el ensayo confirmó el caso. Al minuto 11:45, muestren el resultado disponible. Si sigue en curso o falla, abran la evaluación de respaldo. El archivo `caso_respaldo_20min.pdf` ya incluye una evaluación hecha con Codex y datos simulados, con P=2, I=2 y banda Media. Su activo ACT-FICTICIO pertenece a ese ejemplo. También pueden usar las láminas 7 y 9. La demo termina en revisión local.

#pagebreak()
= Integrante 1 · Arquitectura y alcance

#section([00:00–01:20], [Abrir con el problema], [Lámina 1 y formulario local.], [
  «Una deficiencia es un reporte, por ejemplo que una restauración podría reintroducir correos estudiantiles que ya se rectificaron.
  Para convertirla en una propuesta de riesgo debemos vincularla a un activo, identificar qué puede pasar, justificar la evaluación y definir una prueba de eficacia. Ese es el problema que resuelve nuestro agente.

  »Vamos a seguir una ejecución y mostrar los puntos donde el sistema valida datos. Entramos con un objetivo y podemos recibir una deficiencia estructurada. Salimos con un escenario, evidencias, tratamiento y monitoreo. En la demo usaremos EC2-DEMO como soporte técnico de un tratamiento simulado de correos de contacto estudiantil. Fíjense en el código del activo y en la consecuencia para la persona titular».

  *Acción en pantalla.* Selecciona el caso EC2 y lanza una evaluación si el ensayo fue exitoso. Cambia a la lámina 2 mientras corre.
])

#section([01:20–03:20], [Recorrer la arquitectura], [Lámina 2 y `web_app.py` en `start_agent_run`.], [
  «El navegador envía un POST con JSON a Flask. Ese endpoint valida tipo de tarea, tamaño del objetivo, estructura del contexto y configuración de los servicios. Si la solicitud es válida, `RunStore` crea un identificador, devuelve HTTP 202 y entrega el trabajo a un hilo. El 202 significa que la tarea fue aceptada y el resultado aún está pendiente.

  »Con el ID, JavaScript consulta el endpoint de estado y muestra la traza. El servidor admite dos tareas concurrentes. El estado activo vive en memoria. Si el servidor se reinicia, una tarea en ejecución se pierde. Una vez que termina y se guarda, el resultado o el error quedan en SQLite y el historial los puede recuperar.

  »Este diseño separa la latencia de consultas y del modelo de la petición inicial. La traza expone la herramienta y su resultado operativo. Si una evaluación falla, el usuario puede ver en qué paso ocurrió».
])

#section([03:20–05:00], [Delimitar el contrato], [Lámina 3 y el esquema en `/api/risks/contract`.], [
  «El contrato 1.4 admite una deficiencia con ID estable, descripción y, opcionalmente, IDs de activo y fichas documentales. El texto de esa deficiencia se conserva como reporte pendiente de corroboración. Al cerrar el escenario se verifica que el activo citado exista entre los registros consultados y que coincida con el que refiere el reporte, si fue indicado.

  »GESTITEL aporta registros operativos, controles y matriz. El documento ISO se consulta desde un corpus local separado. El conector accede a recursos permitidos y pagina la lectura, con hasta seis consultas y diez filas por página. En Gestión Documental se recuperan metadatos de la ficha. El contrato para recibir deficiencias existe en el servidor local. La entrega automática por el agente de alta dirección requiere conectar su sistema a ese contrato».
])

#handoff([«Ya vimos cómo entra el caso. Ahora veremos cómo decide el agente qué herramienta consultar y cómo conserva las fuentes».])

#pagebreak()
= Integrante 2 · Motor, proveedor y RAG

#section([05:00–06:50], [Explicar el ciclo de decisión], [Lámina 4 y `available_tools()`.], [
  «Al iniciar solo se ofrece `cargar_skill`. La skill activa, `gestion_riesgos.md`, contiene el procedimiento que el modelo recibe como resultado de esa herramienta. La guía se basa en ISO 27701:2025 para el proceso y en la documentación técnica de GESTITEL para el cálculo. El archivo Markdown establece instrucciones de trabajo.

  »Luego preparamos el contexto con activos, procesos y matriz. El modelo puede solicitar más registros o buscar fragmentos de la norma. Python valida con Pydantic y ejecuta la acción permitida para esa fase. El agente devuelve el resultado de la herramienta y el modelo elige la siguiente acción. Sin matriz compatible, la herramienta de cálculo queda fuera. Después de calcular, el flujo restringe la siguiente acción a finalizar.

  »El ciclo continúa hasta obtener un resultado válido o detectar un bloqueo. El conector limita sus consultas operativas a seis por evaluación. La evaluación puede terminar como evidencia insuficiente».
])

#section([06:50–08:15], [Abrir el adaptador], [Lámina 5 y `antigravity_provider.py`.], [
  «Por defecto usamos Antigravity CLI (`agy`) con la sesión local autenticada, sin necesidad de API key (y mantenemos `codex_provider.py` y Groq como proveedores seleccionables con `RISK_AI_PROVIDER`). El adaptador entrega las herramientas disponibles y solicita una salida JSON estructurada mediante `--json-schema`. El campo de herramienta está restringido a los nombres permitidos, y los argumentos se decodifican y vuelven a validar en Python. Por defecto usa `gemini-4-hydrogen-low` configurable con `ANTIGRAVITY_MODEL`.

  »Cada llamada corre con `--sandbox`, `--disable-slash-commands`, `--output-format json` y un directorio de trabajo temporal. El subproceso recibe únicamente las variables de entorno necesarias para la CLI, aislando credenciales como las de GESTITEL. Como los fragmentos seleccionados sí llegan al proveedor, el caso de demostración es ficticio y se revisa qué datos pasan al contexto».
])

#section([08:15–10:00], [Seguir una cita hasta su página], [Lámina 6 y una cita ISO recuperada en el respaldo.], [
  «Para recuperar referencias de la norma, partimos de la copia aportada con OCR. Pypdf extrae texto por página y el cargador crea fragmentos de hasta 800 caracteres con un solape de 150. El solape conserva contexto cuando una idea cruza dos fragmentos. Cada fragmento mantiene identificador, nombre de archivo y página. La búsqueda es léxica: TF-IDF con scikit-learn o una implementación local de BM25 como alternativa.

  »El agente filtra su recuperación normativa a la copia OCR de ISO 27701:2025. El resultado puede citar un ID recuperado y su página, y el lector puede cotejar la cita con el escaneo. También hay fuentes operativas que vienen de GESTITEL con sus propios IDs. Esta distinción permite defender por separado la procedencia de una directriz y la evidencia que sustenta el escenario».
])

#handoff([«La norma guía el proceso. Ahora veremos cómo se obtiene el puntaje con la matriz activa de GESTITEL y cómo se lee el resultado».])

#pagebreak()
= Integrante 3 · Valoración y demostración

#section([10:00–11:45], [Reproducir un cálculo], [Lámina 7 y `calculate()` en `risk.py`.], [
  «La matriz activa aporta escala, descriptores y bandas. En la consulta previa el registro activo era el 2, una matriz de cuatro por cuatro. El código comprueba que la escala sea compatible y que los intervalos cubran los puntajes de 1 a 16 sin solapamiento.

  »En el ejemplo suponemos probabilidad 2, baja, por una restauración ocasional, e impacto 2, menor, si detectamos el error antes de enviar avisos y lo corregimos a corto plazo. Multiplicamos 2 por 2 y obtenemos 4. Según la banda de 4 a 7, el resultado es medio. Si el aviso ya se envió a un tercero, volvemos a evaluar el impacto. La justificación de P e I es una estimación revisable. La multiplicación y la asignación de banda las ejecuta Python.

  »El Anexo 02, página 16, del diccionario de GESTITEL documenta el producto, y el Anexo 04, página 10, documenta la resolución de la severidad por banda. La matriz se consulta en GESTITEL en cada ejecución que la necesita».
])

#section([11:45–13:55], [Demostrar trazabilidad], [Resultado del caso EC2 y lámina 8 como mapa.], [
  *11:45–12:15.* Abre la traza. Señala carga de la guía y recuperación de contexto. Si abrió el resultado guardado, indica que es un respaldo del ensayo.

  *12:15–13:00.* Sigue un escenario. Señala el tratamiento simulado, cómo se revierte una rectificación y qué efecto puede tener sobre el titular. En «Evidencia y referencias» verifica el ID del activo. Muestra A.1.3.7 y B.1.3.7, páginas PDF 22 y 33, cuando aparezcan en el informe. Si el caso en vivo no las incluyó, abre el informe de respaldo.

  *13:00–13:35.* Abre «Justificación y privacidad» y «Matriz, fuentes y alcance». Explica en una frase por qué se eligió cada valor y ubícalo en la matriz. Usa los valores que aparecen en la ejecución. El 2 por 2 de la lámina es un ejemplo separado.

  *13:35–13:55.* Señala el plan de monitoreo. Si no se obtuvo puntuación, muestra la información faltante. Si el servicio o proveedor está indisponible, usa las láminas 7 y 9.
])

#section([13:55–15:00], [Pasar del escenario al tratamiento], [Lámina 9.], [
  «Al restaurar una copia antigua, los correos rectificados después de su creación pueden volver a su valor anterior. Esto afecta la integridad del tratamiento. El titular puede dejar de recibir avisos y, si la dirección antigua pertenece a otra persona, terceros podrían recibirlos. La existencia de la ficha del activo se comprueba en GESTITEL. El tratamiento, la restauración y su impacto son supuestos del caso ficticio.

  »La medida es restaurar en un entorno aislado, reaplicar los cambios posteriores al punto de recuperación y comparar el resultado con el registro de rectificaciones. Pedimos un acta y el resultado de la conciliación. El criterio para reabrir es que queden cero rectificaciones revertidas. La orientación B.1.3.7 de ISO 27701 respalda que las correcciones se propaguen a los sistemas correspondientes».
])

#handoff([«El riesgo ya tiene una propuesta y un criterio de eficacia. Falta explicar cómo se conserva la evidencia y qué pasa si alguien decide publicar».])

#pagebreak()
= Integrante 4 · Verificación, persistencia y cierre

#section([15:00–16:40], [Interpretar el seguimiento], [Lámina 10 y, si está disponible, historial local.], [
  «El seguimiento consulta evaluaciones en GESTITEL y conserva por separado la fecha, el resultado de eficacia y el período. En nuestra lectura de referencia del 10 de diciembre de 2026 de 27 evaluaciones visibles, 23 tenían vacía la fecha de verificación y cuatro tenían fecha de 2025. La falta de fecha indica un registro por comprobar. Para determinar si un tratamiento es eficaz también revisamos sus pruebas y el estado reportado.

  »El resultado y la traza se guardan en SQLite. Una observación de revisión se registra como un evento separado con fecha, decisión y huella SHA-256 del resultado revisado. Si alguien reabre el caso desde el historial puede recuperar la fuente, el cálculo y las observaciones. El PDF y el JSON permiten inspeccionar la misma evaluación».
])

#section([16:40–18:25], [Explicar consistencia en la publicación], [Lámina 11 y `confirm()` en `publication.py`.], [
  «Publicar es un flujo posterior. Se prepara una vista previa con una huella del payload y se solicita confirmación explícita. En la confirmación se comprueba la huella, el plazo de vigencia y que el contexto remoto siga igual al revisado. Aquí interesa una situación concreta: puede cambiar la matriz o el activo entre la vista previa y el clic de confirmación. En ese caso se rechaza el envío hasta reevaluar el caso.

  »La publicación reserva el envío con una transacción en SQLite. Así una segunda solicitud concurrente puede ver que ya hay una operación registrada. Después de escribir, se relee el registro remoto para verificarlo. Si el resultado queda incierto, el equipo consulta el estado mediante conciliación antes de decidir si hubo una escritura. En la exposición mostramos este flujo sin confirmar un envío en GESTITEL».
])

#section([18:25–20:00], [Cerrar con verificación y límites], [Lámina 12.], [
  «Cerramos con tres comprobaciones. Primero, hay pruebas de validación del activo, referencias, proveedores y escalas. Segundo, verificamos el flujo con Antigravity CLI (`agy`) y un caso sintético de respaldo generado con Codex, además de la exportación PDF. Tercero, podemos seguir el resultado desde los registros y páginas de origen hasta el puntaje y el plan de monitoreo.

  »El alcance es acotado: las lecturas son paginadas, los documentos de GESTITEL aportan sus fichas, y el OCR puede requerir contraste con la imagen original. El cálculo es reproducible, aunque la estimación de P e I y las decisiones de tratamiento requieren revisión. El riesgo residual queda pendiente hasta que se verifique la eficacia de las medidas.

  »Lo demostrable del sistema es que la propuesta se puede revisar dato por dato. Podemos señalar qué activo se consultó, qué matriz se aplicó, qué falta y cómo verificar el tratamiento».
])

#handoff([Termina la última frase al minuto 20. Deja la lámina 13 para consultas posteriores o para una interrupción técnica.])

#pagebreak()
= Respuestas de respaldo

== ¿Qué hace que sea un agente?

Selecciona la próxima herramienta a partir de los resultados previos. El conjunto de herramientas cambia con la fase y el servidor conserva la validación de argumentos y evidencia.

== ¿Qué se puede reproducir?

Con los mismos valores P e I y las mismas bandas, Python vuelve a obtener el mismo puntaje y severidad. La selección de P e I depende de evidencia y supuestos. El informe guarda esos valores y la versión de la matriz.

== ¿La fórmula viene de ISO?

La fórmula P×I está documentada en el Anexo 02 de GESTITEL. Su matriz activa aporta escalas y bandas. ISO/IEC 27701:2025 orienta la evaluación y el tratamiento de riesgos de privacidad.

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

Conserven el contrato, una justificación P×I y el enlace de evidencia. Resuman la explicación de TF-IDF o la vista previa si una interrupción deja menos tiempo. Mantengan el límite de cinco minutos por integrante.
