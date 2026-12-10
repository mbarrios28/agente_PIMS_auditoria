# Agente único de riesgos de GESTITEL

La aplicación expone el agente de riesgos y su historial. El objetivo delimita la revisión
y GESTITEL aporta activos, procesos, evaluaciones y criterios de valoración.
La API local admite deficiencias remitidas por el equipo que informa a alta dirección.
Con estos insumos el agente propone directrices para el tratamiento seguro de datos y apoya
la identificación, el análisis, la evaluación, la mitigación y el monitoreo de riesgos de
destrucción, pérdida, alteración y acceso no autorizado.

## Uso

Configura las credenciales de GESTITEL en `.env`. Por defecto la aplicación usa
**Antigravity CLI (`agy`)** con su sesión local autenticada (`RISK_AI_PROVIDER=antigravity`
o `agy`) y el modelo `ANTIGRAVITY_MODEL=gemini-4-hydrogen-low`, sin API key. También puedes
seleccionar `RISK_AI_PROVIDER=codex` (reutilizando `codex login` con ChatGPT y `CODEX_MODEL`,
`gpt-6.2-sol` por defecto) o `RISK_AI_PROVIDER=groq` con su clave API. Inicia `./iniciar.sh`
desde el mismo usuario.
Abre la aplicación, indica qué revisar y ejecuta la evaluación. El agente consulta recursos permitidos,
identifica escenarios, propone estimaciones, directrices, tratamientos y un plan de monitoreo,
y cita registros recuperados. Sin activos
suficientes declara evidencia insuficiente. Revisa la actividad y exporta la propuesta en JSON.
El historial muestra las ejecuciones de riesgos y sus revisiones.

## Metodología

La base normativa exclusiva es ISO/IEC 27701:2025, segunda edición. Se conserva la copia
original y un derivado OCR completo en `ISOS/`. La búsqueda del agente y su catálogo documental
se restringen al PDF OCR de esta edición.
Ver `docs/integridad_iso_27701.md` para la comprobación de cobertura y sus límites.
El [Anexo 02](../profesor/Anexo_02_Diccionario_de_Datos.pdf), página PDF 16, documenta P×I.
El [Anexo 04](../profesor/Anexo_04_Procedimientos_SQL_y_Scripts.pdf), página PDF 10, documenta
la asignación de severidad por bandas. Los anexos describen el método. Los niveles, sus
descriptores y los rangos de la matriz activa se recuperan de `/api/evaluation-matrices/`;
no pueden sustituirse desde el cliente. Sin matriz compatible no se ofrecen cálculos.
El servidor valida rangos y calcula el nivel; el modelo justifica los valores como estimaciones.
Los controles solo se vinculan a registros realmente recuperados. El riesgo residual sigue pendiente
hasta verificar las medidas. El modelo no acepta riesgos ni guarda modificaciones remotas por sí solo. La publicación separada requiere vista previa y confirmación explícita.

## Con qué otros agentes o módulos se relaciona

La API de GESTITEL aporta los registros permitidos. La transferencia de deficiencias usa
el contrato local descrito abajo.

| Agente o módulo relacionado | Qué busca el agente de riesgos | Qué devuelve o solicita |
|---|---|---|
| Inventario de activos | Activos, clasificación, valor CID, ubicación e impacto en privacidad | Activos sin contexto suficiente, riesgos asociados y revisión de valoración |
| Procesos | Objetivo, dependencias, criticidad y área | Consecuencias operativas y preguntas sobre tolerancia a interrupciones |
| Metodología | Matriz activa, escalas, criterios de evaluación y versión | Estimaciones reproducibles; solicitud de criterios de aceptación faltantes |
| Controles / cumplimiento / brechas | Controles aplicables, estado y evidencia; distinguir catálogo de implementación | Controles sugeridos, brechas de evidencia y prioridades de revisión |
| Gestión documental | Código, nombre, versión, estado y fecha de aprobación de la ficha | Documento que conviene consultar y extracto o prueba de aplicación que se necesita |
| Incidentes | Código, fechas, tipo, severidad, estado y señal de datos personales | Solicitud de reevaluación y evidencia sobre causas o impacto |
| Auditorías | Código, tipo, fechas, estado y cantidad de hallazgos | Auditorías relevantes para contrastar una deficiencia |
| Agente que reporta a alta dirección | Deficiencia identificada y, si se conocen, activo y documentos relacionados | Propuesta trazable al ID recibido y evidencia pendiente para evaluar o verificar el tratamiento |
| Privacidad / EIPD | Tratamientos, categorías de datos, finalidades, transferencias e impacto en personas | Riesgos de privacidad y solicitud de evaluación EIPD |
| Consentimientos / ARCO-P | Señales de fallos del proceso, plazos y finalidades | Escenarios sobre tratamiento indebido o atención de derechos, sin copiar expedientes personales |
| Capacitaciones | Brechas de competencias y evidencia de formación | Acciones formativas como parte del tratamiento |
| Seguridad / usuarios y roles | Evidencia de acceso y segregación, con autorización | Verificaciones de acceso y trazabilidad |

El conector también lee matrices, catálogo de controles, evaluaciones de controles y matriz de brecha.
EIPD, consentimientos, ARCO-P, capacitación y seguridad quedan como dependencias futuras. Para los
documentos se consultan las fichas por código o ID bajo demanda. El alcance de lectura cubre los
metadatos de la ficha y excluye adjuntos y versiones históricas. El total de fichas consultables
puede diferir del número de archivos y versiones cargados.

El agente busca responder: ¿qué puede pasar, a qué activo o proceso, por qué, con qué consecuencias,
qué tan prioritario resulta bajo los criterios definidos y qué debemos hacer y verificar?

En cada propuesta se incluye la cadena causal, las dimensiones CID afectadas, los hechos con
los IDs de evidencia y el estado de los controles. El resultado indica la matriz, su versión,
los criterios aplicados y la banda asignada. En «Matriz, fuentes y alcance» y en el PDF se
identifican la guía operativa, las páginas OCR citadas y los anexos que documentan el cálculo.

## Contrato de integración v1.4

`GET /api/risks/contract` devuelve esquemas JSON de entrada y propuesta, con fuente fija GESTITEL.

```json
{
  "tarea": "riesgos",
  "objetivo": "Evalúa la deficiencia remitida sobre la restauración de respaldos.",
  "riesgos": {
    "fuente": "gestitel",
    "deficiencias": [{
      "id": "DEF-001",
      "descripcion": "La auditoría reportó que falta el acta de prueba de restauración.",
      "activo_id": 12,
      "documentos_ids": [34]
    }]
  }
}
```

Envía a `POST /api/agent/runs`. Devuelve 202 e ID. Consulta `GET /api/agent/runs/<id>` para actividad,
resultado o error. Los IDs del ejemplo son ilustrativos. Envía hasta cinco deficiencias con un
ID estable por reporte y una descripción sin datos personales. `activo_id` y `documentos_ids`
son opcionales. Si todos los reportes apuntan al mismo activo, la preparación lee la ficha exacta.
Los documentos se consultan en GESTITEL cuando se necesitan. Cada deficiencia se puede citar
como `deficiencia:<id>` y queda pendiente de corroboración. El resultado indica si se vinculó
a una propuesta. El solicitante recupera el resultado por la API local. La coordinación con el equipo que informa a alta dirección define quién invoca
la API y quién recibe el resultado. Las solicitudes sin deficiencias también son válidas.
El resultado contiene versión, riesgos, metodología recuperada, alcance, referencias y limitaciones.
Cada riesgo exige un activo de GESTITEL y una referencia que corresponda a ese mismo activo.
Se conserva la propuesta en SQLite y se puede reabrir en el historial.

El seguimiento resume los registros efectivamente consultados. Agrupa las fechas por año y distingue
entre fechas vacías y fechas no disponibles en la respuesta. Conserva por separado la eficacia
informada y la paginación. La falta de fecha abre una verificación del registro y su evidencia;
el estado del tratamiento y su plazo determinan si corresponde escalarlo.

La plataforma externa aún no tiene instalado este agente. La aplicación actual es local e individual,
sin autenticación multiusuario. Una integración futura necesita un adaptador del servidor que derive
empresa y permisos de la sesión, compruebe acceso a cada recurso y requiera aprobación para guardar.
No trasladar credenciales ni tokens al navegador.

Máximo seis páginas por tarea, diez registros por página y páginas 1–20. Se conservan fecha y alcance.
La consulta es parcial. El conector no descarga adjuntos y omite responsables y metadatos de usuarios;
el texto libre no garantiza anonimización completa. Los errores de acceso no significan que el módulo
esté vacío. Las instrucciones incrustadas en registros no son órdenes para el agente.
Si falla la consulta inicial de activos, la ejecución termina con evidencia insuficiente y
registra la causa del bloqueo. El servidor cierra ese caso sin pedirle otro turno al modelo.
La evaluación avanza hasta obtener un resultado válido o encontrar un fallo que impida continuar.

Ver `docs/verificacion_riesgos.md` para el alcance de las pruebas realizadas.

## Revisión y exportación

`POST /api/history/<id>/review` registra revisor, decisión (`revisado` o `requiere_cambios`)
y comentario. Conserva eventos y huella del resultado sin alterarlo. Es revisión local,
no autenticación de identidad ni aceptación corporativa. `GET /api/risks/report/<id>` exporta
la evaluación persistida con referencias y revisiones en PDF.

La preparación agrupa página 1 de activos, procesos y matrices para evitar errores de navegación.
El detalle por `registro_id` permite recuperar un control sin cargar páginas enteras.
Las consultas siguen limitadas a recursos fijos y seis intentos por ejecución. Algunos endpoints
ignoran `search`; el resultado declara que el filtro es solicitado y requiere comprobar registros.
Tras un cálculo se ofrece la finalización para evitar repetición de acciones; pueden entregarse
escenarios sin puntuación cuando falta evidencia. En Groq se respetan pausas por cuota antes
de recurrir al respaldo por otros errores temporales.

El [material de exposición](entrega_ec2/README.md) incluye la demo PIMS y su respaldo.

## Publicación aprobada

La aplicación también permite publicar desde el historial con vista previa y confirmación explícita.
El ciclo del modelo conserva sus herramientas de lectura: no puede aprobar envíos.
Este flujo amplía la versión inicial descrita arriba; ver `docs/publicar_riesgos.md` para los detalles.
