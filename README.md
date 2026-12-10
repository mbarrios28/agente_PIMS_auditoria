# Agente de riesgos de GESTITEL

Aplicación dedicada exclusivamente al agente de riesgos. El contexto operativo y la matriz
se recuperan de GESTITEL; no admite contexto manual, SQL ni metodologías enviadas por el cliente.
El usuario escribe únicamente el objetivo de revisión.

## Inicio

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
# Configura .env siguiendo .env.example.
./iniciar.sh
```

Abre http://127.0.0.1:5000. Puedes cambiar el puerto con `PORT=5051 ./iniciar.sh`.

Con `RISK_AI_PROVIDER=codex`, instala Codex CLI, inicia sesión con tu cuenta de
ChatGPT mediante `codex login` y ejecuta la aplicación desde ese mismo usuario.
Selecciona el modelo con `CODEX_MODEL` en `.env`. El valor predeterminado es
`gpt-6.2-sol`. El modelo tiene que estar disponible para esa cuenta.
La evaluación consume la cuota de esa sesión. Configura `GESTITEL_USERNAME` y
`GESTITEL_PASSWORD` para consultar los registros. [Autenticación de Codex](https://learn.chatgpt.com/docs/auth).

Las instalaciones con `GROQ_API_KEY` pueden seleccionar `RISK_AI_PROVIDER=groq`
y habilitar Gemini como respaldo con `GEMINI_API_KEY`. Con `RISK_AI_PROVIDER=antigravity`
(o `agy`), el agente usa la sesión local de Antigravity CLI (`agy`) y el modelo
configurado en `ANTIGRAVITY_MODEL` (`gemini-4-hydrogen-low` por defecto), sin API key.
Cuando la selección queda vacía, la aplicación usa Groq si encuentra su clave y Codex en los demás casos.

## Funcionamiento

El agente consulta activos, procesos, evaluaciones de riesgos, matriz y controles mediante recursos
permitidos de https://unsa.27k.pe. Propone escenarios, estimaciones y tratamientos con referencias,
supuestos e información faltante. Si no hay activos suficientes, declara evidencia insuficiente.
La publicación en GESTITEL requiere vista previa y confirmación explícita; el modelo no escribe ni acepta riesgos por sí solo. La integración visual dentro de la plataforma externa
requiere su código o un adaptador acordado con sus administradores.

La evaluación continúa hasta que entrega un resultado o encuentra un fallo que impide avanzar.
Las llamadas individuales conservan sus tiempos de espera. Las lecturas de GESTITEL conservan
su alcance paginado.

La interfaz contiene evaluación e historial del mismo agente. SQLite conserva los resultados
y las revisiones locales de cada evaluación.

La fórmula P×I se documenta en el Anexo 02 (página PDF 16) y la asignación por bandas en el
Anexo 04 (página PDF 10). Los descriptores y rangos se obtienen de la matriz activa en GESTITEL.
El informe incluye las fuentes y el criterio aplicado a cada eje. La base normativa es exclusivamente
ISO/IEC 27701:2025; la copia aportada completa y su OCR están en `ISOS/`.
La búsqueda del agente se restringe a esta edición y no certifica cumplimiento.
Ver [cobertura e integridad de la copia](docs/integridad_iso_27701.md).

## API

- `GET /api/status`: configuración de IA y GESTITEL. Usa `?detalle=0` para obtener solo el estado de configuración y el proveedor.
- `POST /api/agent/runs`: inicia exclusivamente una tarea de riesgos.
- `GET /api/agent/runs/<id>`: actividad, resultado o error.
- `GET /api/risks/contract`: contrato v1.4 con análisis técnico y referencias por escenario.
- `GET /api/history` y `/api/history/<id>`: historial de riesgos.

```json
{"tarea":"riesgos","objetivo":"Consulta activos y matriz activa; propone riesgos respaldados por registros."}
```

No se admiten `contexto`, `metodologia`, `sql` ni otras tareas. La API valida este límite y el agente
no tiene otros modos. Los documentos locales aportan respaldo normativo, no contexto operativo.

## Validación y alcance

```bash
.venv/bin/python -m unittest discover -s tests -v
node --check web/static/app.js
node --check web/static/risk.js
```

Servidor local individual sin autenticación multiusuario. En modo IA se envían al proveedor el objetivo,
las descripciones de deficiencias recibidas y registros seleccionados. Las credenciales permanecen en el servidor. El historial se guarda en
`data/history.sqlite3`; la carpeta y `.env` están excluidas de Git.

[Guía, relaciones entre módulos y contrato](docs/agente_riesgos.md).
[Verificación y limitaciones](docs/verificacion_riesgos.md).

## Exposición técnica y demo PIMS

El [material de exposición de 20 minutos](docs/entrega_ec2/README.md) contiene las
diapositivas, el guion para cuatro integrantes y el informe de respaldo de la misma demo.
El caso evalúa la reversión de rectificaciones de datos personales tras restaurar un respaldo.
El activo ACT-HW-001 de EC2-DEMO identifica el soporte técnico del ejercicio y el tratamiento
de correos estudiantiles es ficticio.

Verifica el entorno con `.venv/bin/python scripts/preparar_exposicion.py` y usa
**Usar caso EC2** en la interfaz o `.venv/bin/python scripts/ensayo_ec2.py`.

## Registro en el panel de riesgos

Desde cada propuesta puedes preparar una vista previa para crear o actualizar un riesgo.
El envío exige aprobación y conserva trazabilidad; no acepta riesgos residuales.
Consulta [el flujo de publicación](docs/publicar_riesgos.md) para los campos, límites y recuperación.
