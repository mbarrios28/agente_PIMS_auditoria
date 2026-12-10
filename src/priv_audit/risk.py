"""Contratos y cálculo reproducible de propuestas; ninguna escritura en GESTITEL."""
import hashlib
import json
from datetime import date
from decimal import Decimal
from typing import Annotated, Literal
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

PROCEDURES_FILE = 'profesor/Anexo_04_Procedimientos_SQL_y_Scripts.pdf'
DATA_DICTIONARY_FILE = 'profesor/Anexo_02_Diccionario_de_Datos.pdf'
RISK_GUIDE_FILE = 'src/priv_audit/skills/gestion_riesgos.md'


class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid', str_strip_whitespace=True)


class Band(Strict):
    nivel: Literal['BAJO', 'MEDIO', 'ALTO', 'CRITICO']
    minimo: int = Field(ge=1, le=10000)
    maximo: int = Field(ge=1, le=10000)


class Methodology(Strict):
    nombre: str = Field(min_length=3, max_length=200)
    version: str = Field(min_length=1, max_length=100)
    escala: int = Field(ge=2, le=10)
    formula: Literal['P*I'] = 'P*I'
    origen: Literal['matriz_gestitel'] = 'matriz_gestitel'
    matriz_id: str | None = None
    bandas: list[Band] = Field(min_length=1, max_length=10)

    @model_validator(mode='after')
    def coverage(self):
        covered = set()
        for band in self.bandas:
            values = set(range(band.minimo, band.maximo + 1))
            if band.minimo > band.maximo or covered & values:
                raise ValueError('Rangos invertidos o superpuestos.')
            covered |= values
        if covered != set(range(1, self.escala ** 2 + 1)):
            raise ValueError('Los rangos deben cubrir exactamente 1 hasta escala².')
        return self


def from_gestitel(row):
    """Reutiliza matriz; P*I sigue siendo una propuesta, no fórmula verificada del backend."""
    scale = row['dimension']
    for axis in ('P', 'I'):
        values = sorted(Decimal(str(x['value'])) for x in row['levels'] if x['axis'] == axis)
        if values != list(range(1, scale + 1)):
            raise ValueError('La matriz usa escalas no soportadas; revisar manualmente.')
    names = {'L': 'BAJO', 'M': 'MEDIO', 'H': 'ALTO', 'C': 'CRITICO'}
    return Methodology(nombre=row['name'], version=str(row.get('updated_at') or row['id']),
        escala=scale, origen='matriz_gestitel', matriz_id=str(row['id']),
        bandas=[Band(nivel=names[x['level']], minimo=x['min_value'], maximo=x['max_value'])
                for x in row['risk_ranges']])


class RiskRead(Strict):
    motivo: str = Field(min_length=3, max_length=350)
    modulo: Literal['assets', 'processes', 'risk-evaluations', 'evaluation-matrices',
                    'annex-a-controls', 'annex-a-assessments', 'gap-requirements', 'documents', 'audits', 'incidents']
    pagina: int = Field(default=1, ge=1, le=20)
    registro_id: int | None = Field(default=None, ge=1, le=1000000, description='ID de registro para consultar solo ese elemento por su ruta de detalle.')
    busqueda: str = Field(default='', max_length=120, description='Filtro opcional de búsqueda por código, nombre u otro criterio admitido por el recurso.')


class Calculation(Strict):
    motivo: str = Field(min_length=3, max_length=350)
    probabilidad: int = Field(strict=True, ge=1, le=10)
    impacto: int = Field(strict=True, ge=1, le=10)
    justificacion_probabilidad: str = Field(min_length=10, max_length=1000)
    justificacion_impacto: str = Field(min_length=10, max_length=1000)


class MonitoringPlan(Strict):
    indicador: str = Field(min_length=3, max_length=250)
    criterio_eficacia: str = Field(min_length=3, max_length=350)
    frecuencia_o_fecha: str = Field(min_length=3, max_length=150)
    responsable_propuesto: str = Field(min_length=1, max_length=150)


class TechnicalFact(Strict):
    afirmacion: str = Field(min_length=10, max_length=420, description='Hecho respaldado por la fuente citada.')
    referencias_ids: list[str] = Field(min_length=1, max_length=3)


class TechnicalAnalysis(Strict):
    cadena_causal: str = Field(min_length=20, max_length=850,
        description='Explica cómo la amenaza podría materializarse y producir la consecuencia.')
    dimensiones_cid: list[Literal['confidencialidad', 'integridad', 'disponibilidad']] = Field(min_length=1, max_length=3)
    hechos: list[TechnicalFact] = Field(min_length=1, max_length=4)
    estado_controles: str = Field(min_length=10, max_length=700,
        description='Distingue controles catalogados, declarados y verificados con evidencia.')


class RiskItem(Strict):
    activo: str = Field(min_length=1, max_length=300, description='Copia el código exacto del activo recuperado; no lo resumas ni lo sustituyas por el proceso.')
    amenaza: str = Field(min_length=3, max_length=500)
    vulnerabilidad: str = Field(min_length=3, max_length=500)
    consecuencia: str = Field(min_length=3, max_length=1000)
    referencias: list[str] = Field(min_length=1, max_length=6, description='IDs de evidencia, incluidos el activo de GESTITEL y la deficiencia recibida si origina el escenario.')
    supuestos: list[str] = Field(max_length=8)
    informacion_faltante: list[str] = Field(max_length=8)
    calculo_id: str | None = Field(default=None, description='ID devuelto por calcular_riesgo; omitir si falta información para puntuar.')
    estrategia: Literal['mitigar', 'evitar', 'compartir', 'aceptar_propuesto']
    controles_ids: list[str] = Field(default_factory=list, max_length=8)
    acciones: list[str] = Field(min_length=1, max_length=8)
    responsable_propuesto: str = Field(min_length=1, max_length=150)
    plazo_propuesto: str = Field(min_length=1, max_length=150)
    evidencia_a_solicitar: list[str] = Field(min_length=1, max_length=8)
    requiere_eipd: bool
    impacto_personas: str = Field(default='No determinado; requiere verificar el tratamiento de PII.', max_length=2000)
    rol_tratamiento: Literal['responsable','encargado','ambos','no_determinado'] = 'no_determinado'
    datos_personales: list[str] = Field(default_factory=list, max_length=12)
    directrices_tratamiento: list[str] = Field(default_factory=list, max_length=5)
    plan_monitoreo: MonitoringPlan | None = None
    analisis_tecnico: TechnicalAnalysis


class FinishRisk(Strict):
    motivo: str = Field(min_length=3, max_length=350)
    estado: Literal['propuesta', 'evidencia_insuficiente']
    riesgos: list[RiskItem] = Field(max_length=5)
    limitaciones: list[str] = Field(min_length=1, max_length=10)


RISK_TOOLS = {
    'consultar_contexto_riesgos': (RiskRead, 'Consulta una página de GESTITEL en solo lectura; registra fuente, fecha y alcance.'),
    'calcular_riesgo': (Calculation, 'Calcula P*I con la metodología de la ejecución; valores propuestos, no aceptados. Devuelve calculo_id.'),
    'finalizar_riesgos': (FinishRisk, 'Entrega hasta cinco propuestas con referencias reales o declara evidencia insuficiente. No guarda cambios remotos.'),
}


def calculate(args, methodology):
    if max(args.probabilidad, args.impacto) > methodology.escala:
        raise ValueError('Puntuación fuera de la escala configurada.')
    score = args.probabilidad * args.impacto
    band = next(b for b in methodology.bandas if b.minimo <= score <= b.maximo)
    result = dict(probabilidad=args.probabilidad, impacto=args.impacto, puntaje=score, nivel=band.nivel,
                  banda_aplicada=band.model_dump(),
                  justificacion_probabilidad=args.justificacion_probabilidad,
                  justificacion_impacto=args.justificacion_impacto,
                  metodologia=methodology.model_dump(), estado='estimacion_propuesta',
                  procedencia_formula='GESTITEL, Anexo 02, página PDF 16 (P×I); Anexo 04, página PDF 10 (severidad por bandas).')
    key = hashlib.sha256(json.dumps(result, sort_keys=True).encode()).hexdigest()[:24]
    return dict(result, calculo_id=key)


GestitelId = Annotated[int, Field(strict=True, ge=1, le=1_000_000)]


class ReportedDeficiency(Strict):
    id: str = Field(min_length=1, max_length=80, pattern=r'^[A-Za-z0-9_.-]+$')
    descripcion: str = Field(min_length=10, max_length=750, description='Descripción de la deficiencia sin datos personales.')
    activo_id: GestitelId | None = None
    documentos_ids: list[GestitelId] = Field(default_factory=list, max_length=3)

    @field_validator('documentos_ids')
    @classmethod
    def valid_document_ids(cls, ids: list[int]) -> list[int]:
        if len(set(ids)) != len(ids):
            raise ValueError('Los IDs de documentos deben ser únicos.')
        return ids


class RiskInput(Strict):
    fuente: Literal['gestitel'] = 'gestitel'
    deficiencias: list[ReportedDeficiency] = Field(default_factory=list, max_length=5)

    @field_validator('deficiencias')
    @classmethod
    def unique_deficiencies(cls, items: list[ReportedDeficiency]) -> list[ReportedDeficiency]:
        if len({item.id for item in items}) != len(items):
            raise ValueError('Los IDs de las deficiencias deben ser únicos.')
        return items


def summarize_verification(chunks: list[dict]) -> dict | None:
    """Resume únicamente los registros de evaluación recuperados en esta ejecución."""
    evaluations = [chunk for chunk in chunks if chunk.get('modulo') == 'risk-evaluations']
    if not evaluations:
        return None
    years: dict[str, int] = {}
    missing_dates = []
    unavailable_dates = []
    labels = {'Y': 'eficaz', 'N': 'no_eficaz', 'P': 'pendiente'}
    effectiveness = {label: [] for label in (*labels.values(), 'sin_resultado')}
    for chunk in evaluations:
        reference = chunk['id']
        try:
            row = json.loads(chunk['texto'])
        except json.JSONDecodeError:
            row = {}
        value = row.get('verification_date')
        if 'verification_date' not in row:
            unavailable_dates.append(reference)
        elif value in (None, ''):
            missing_dates.append(reference)
        else:
            try:
                year = str(date.fromisoformat(value).year)
            except (TypeError, ValueError):
                unavailable_dates.append(reference)
            else:
                years[year] = years.get(year, 0) + 1
        effectiveness[labels.get(row.get('is_effective'), 'sin_resultado')].append(reference)
    return dict(
        registros_consultados=len(evaluations), fechas_verificacion_por_anio=years,
        sin_fecha_registrada=missing_dates, fecha_no_disponible=unavailable_dates,
        eficacia_registrada=effectiveness,
    )


class RiskWorkflow:
    def __init__(self, data):
        self.input = RiskInput.model_validate(data)
        self.methodology = None
        self.matrix_criteria = None
        self.calculations = {}
        self.reads = []
        self.asset_lookup_error = None
        self.reported_findings = {
            f'deficiencia:{report.id}': report for report in self.input.deficiencias
        }

    def report_evidence(self) -> dict[str, dict]:
        return {
            key: dict(id=key, fuente=f'Deficiencia recibida / {report.id}',
                      tipo_fuente='deficiencia_reportada', texto=report.model_dump_json())
            for key, report in self.reported_findings.items()
        }

    def methodology_sources(self, agent, risks: list[dict]) -> list[dict]:
        from .rag_loader import RISK_NORMATIVE_SOURCE

        normative_pages = sorted({
            citation['pagina'] for item in risks for citation in item['referencias']
            if citation['fuente'] == RISK_NORMATIVE_SOURCE and isinstance(citation['pagina'], int)
        })
        sources = [
            dict(nombre='Guía de gestión de riesgos', archivo=RISK_GUIDE_FILE, tipo='guia_operativa',
                 uso='Procedimiento de identificación, valoración, tratamiento y monitoreo.'),
            dict(nombre='ISO/IEC 27701:2025', archivo=f'ISOS/{RISK_NORMATIVE_SOURCE}', tipo='norma_ocr',
                 uso=('Corpus normativo OCR, con las páginas citadas en esta propuesta.' if normative_pages else
                      'Disponible en el corpus normativo OCR. La propuesta no incluye citas de esta fuente.'),
                 paginas_pdf=normative_pages),
        ]
        if self.methodology:
            chunk = agent.evidence.get(f'evaluation-matrices:{self.methodology.matriz_id}', {})
            sources.append(dict(
                nombre=self.methodology.nombre, tipo='matriz_gestitel',
                uso='Criterios de probabilidad, impacto y bandas recuperados de /api/evaluation-matrices/.',
                registro_id=self.methodology.matriz_id, url=chunk.get('url'),
                consultado_en=chunk.get('consultado_en'),
            ))
        if any(item['evaluacion'] for item in risks):
            sources.extend([
                dict(nombre='Diccionario de datos de GESTITEL', archivo=DATA_DICTIONARY_FILE,
                     tipo='documentacion_tecnica', paginas_pdf=[16],
                     uso='Documenta P×I para el puntaje controlado.'),
                dict(nombre='Procedimientos SQL y scripts de GESTITEL', archivo=PROCEDURES_FILE,
                     tipo='documentacion_tecnica', paginas_pdf=[10],
                     uso='Documenta la asignación de severidad mediante bandas.'),
            ])
        return sources

    def execute(self, agent, name, args):
        if name == 'consultar_contexto_riesgos':
            from .gestitel import GestitelAccessError, GestitelClient
            if agent.gestitel_reads >= 6:
                raise ValueError('Máximo seis páginas por ejecución.')
            agent.gestitel_reads += 1
            if agent.gestitel_client is None:
                agent.gestitel_client = GestitelClient()
            try:
                result = agent.gestitel_client.read(
                    args.modulo, args.pagina, risk=True,
                    **({'search': args.busqueda} if args.busqueda else {}),
                    **({'record_id': args.registro_id} if args.registro_id else {}),
                )
            except GestitelAccessError as error:
                if args.modulo == 'assets' and not any(read['modulo'] == 'assets' for read in self.reads):
                    self.asset_lookup_error = str(error)
                raise
            if args.modulo == 'assets':
                self.asset_lookup_error = None
            if args.modulo == 'evaluation-matrices':
                result['fragmentos'] = [c for c in result['fragmentos']
                    if '[REGISTRO TRUNCADO' not in c['texto'] and json.loads(c['texto']).get('status') == 'A']
            agent.evidence.update({c['id']: c for c in result['fragmentos']})
            self.reads.append(dict(
                {key: result[key] for key in ('modulo', 'pagina', 'total', 'consultado_en')},
                busqueda=result.get('busqueda', ''), registro_id=result.get('registro_id'),
                registros_recuperados=len(result['fragmentos']), hay_siguiente=result.get('hay_siguiente'),
            ))
            if args.modulo == 'risk-evaluations':
                result['seguimiento_evaluaciones'] = summarize_verification(list(agent.evidence.values()))
            if args.modulo == 'evaluation-matrices':
                active = [json.loads(c['texto']) for c in result['fragmentos']
                          if '[REGISTRO TRUNCADO' not in c['texto']]
                active = [r for r in active if r.get('status') == 'A' and r.get('usage') in ('A', 'R')]
                if len(active) == 1:
                    method = from_gestitel(active[0])
                    if self.methodology and method != self.methodology:
                        self.calculations.clear()
                    self.methodology = method
                    self.matrix_criteria = {
                        axis: sorted([
                            dict(valor=int(Decimal(str(level['value']))),
                                 nombre=level.get('name') or '', descripcion=level.get('description') or '')
                            for level in active[0]['levels'] if level['axis'] == axis
                        ], key=lambda item: item['valor'])
                        for axis in ('P', 'I')
                    }
            result['metodologia'] = self.methodology.model_dump() if self.methodology else None
            if args.modulo == 'evaluation-matrices':
                result['criterios_matriz'] = self.matrix_criteria
            return result
        if name == 'calcular_riesgo':
            if self.methodology is None:
                raise ValueError('Consulta la matriz activa antes de calcular; no se asume escala.')
            result = calculate(args, self.methodology)
            if self.matrix_criteria:
                result['criterios_aplicados'] = {
                    axis: next(level for level in self.matrix_criteria[axis] if level['valor'] == value)
                    for axis, value in (('P', args.probabilidad), ('I', args.impacto))
                }
            self.calculations[result['calculo_id']] = result
            return result
        if args.estado == 'evidencia_insuficiente' and args.riesgos:
            raise ValueError('Una abstención no entrega riesgos propuestos.')
        if args.estado == 'propuesta' and not args.riesgos:
            raise ValueError('Entrega riesgos o declara evidencia insuficiente.')
        blocked = args.estado == 'evidencia_insuficiente' and self.asset_lookup_error is not None
        if not blocked and not any(r['modulo'] == 'assets' for r in self.reads):
            raise ValueError('Consulta activos antes de concluir sobre GESTITEL.')
        risks = []
        for item in args.riesgos:
            cited_ids = set(item.referencias)
            for fact in item.analisis_tecnico.hechos:
                if not cited_ids.issuperset(fact.referencias_ids):
                    raise ValueError('Cada hecho técnico debe citar IDs incluidos en referencias del escenario.')
            refs = []
            for key in item.referencias:
                chunk = agent.evidence.get(key)
                if chunk is None:
                    raise ValueError('Referencia no recuperada. Usa un ID real de: ' + ', '.join(
                        f"{c['id']} ({c['fuente']})" for c in agent.evidence.values()))
                refs.append(dict(fragmento_id=key, fuente=chunk['fuente'], cita=chunk['texto'][:400],
                                 url=chunk.get('url'), pagina=chunk.get('pagina'), tipo_fuente=chunk.get('tipo_fuente'),
                                 consultado_en=chunk.get('consultado_en')))
            if self.input.fuente == 'gestitel':
                # El activo de una propuesta remota debe coincidir con un registro recuperado.
                assets = [json.loads(c['texto']) for c in agent.evidence.values()
                          if c.get('modulo') == 'assets' and '[REGISTRO TRUNCADO' not in c['texto']]
                match = [r for r in assets if item.activo in (str(r.get('id')), r.get('code'), r.get('name'))]
                cited_assets = [json.loads(agent.evidence[k]['texto']) for k in item.referencias
                                if agent.evidence[k].get('modulo') == 'assets'
                                and '[REGISTRO TRUNCADO' not in agent.evidence[k]['texto']]
                if not match or not any(r.get('id') == m.get('id') for r in cited_assets for m in match):
                    raise ValueError('El activo y su referencia deben coincidir. Opciones recuperadas: ' + ', '.join(
                        f"activo={r.get('code') or r.get('id')}, referencia=assets:{r.get('id')}" for r in assets))
                cited_ids = {asset['id'] for asset in cited_assets if asset in match}
                for key in item.referencias:
                    report = self.reported_findings.get(key)
                    if report and report.activo_id is not None and report.activo_id not in cited_ids:
                        raise ValueError('La deficiencia citada corresponde a otro activo de GESTITEL.')
            controls = []
            for key in item.controles_ids:
                chunk = agent.evidence.get(key)
                if not chunk or chunk.get('modulo') not in ('annex-a-controls', 'annex-a-assessments'):
                    raise ValueError('El control debe provenir del catálogo o evaluación recuperada.')
                controls.append(dict(fragmento_id=key, fuente=chunk['fuente'], cita=chunk['texto'][:400]))
            calculation = self.calculations.get(item.calculo_id) if item.calculo_id else None
            if item.calculo_id and calculation is None:
                raise ValueError('Usa un calculo_id devuelto por la herramienta: ' + ', '.join(self.calculations))
            if not calculation and not item.informacion_faltante:
                raise ValueError('Sin puntuación, declara la información que falta para evaluar.')
            risks.append(dict(item.model_dump(), referencias=refs, controles=controls,
                              evaluacion=calculation, estado='pendiente_revision_humana',
                              riesgo_residual=None))
        linked_references = {ref for item in args.riesgos for ref in item.referencias}
        agent.result = dict(tipo='riesgos', version_contrato='1.4', estado_respuesta=args.estado,
            riesgos=risks, metodologia=self.methodology.model_dump() if self.methodology else None,
            alcance=self.reads, fuente=self.input.fuente,
            criterios_matriz=self.matrix_criteria, fuentes_metodologia=self.methodology_sources(agent, risks),
            deficiencias=[
                dict(report.model_dump(), vinculada_a_propuesta=key in linked_references)
                for key, report in self.reported_findings.items()
            ],
            seguimiento_evaluaciones=summarize_verification(list(agent.evidence.values())),
            limitaciones=args.limitaciones + [
                'La fórmula P×I y la asignación por bandas se basan en los anexos 02 y 04. La versión desplegada puede diferir.',
                'Las puntuaciones y tratamientos requieren revisión; no se acepta riesgo residual automáticamente.',
                'No se escribieron registros en GESTITEL. Las referencias no prueban suficiencia semántica.'])
        if blocked:
            agent.result['error_contexto'] = self.asset_lookup_error
        return {'entregado': True, 'riesgos': len(risks)}


DEMO_OBJECTIVE = (
    'Evalúa solo ACT-HW-001 del caso EC2-DEMO de GESTITEL como soporte técnico del ejercicio PIMS. '
    'Supuesto del ejercicio: una universidad ficticia trata correos de contacto estudiantil. '
    'Al restaurar un respaldo anterior a una rectificación, podría volver a utilizar un correo incorrecto. '
    'Trata este escenario y sus datos como simulados; la ficha del activo no acredita el tratamiento real. '
    'Explica la pérdida de integridad, las consecuencias para el titular y el posible envío al destinatario incorrecto. '
    'Busca y cita en ISO/IEC 27701:2025 el control A.1.3.7 y su orientación B.1.3.7. '
    'Cita también el activo recuperado y usa la matriz activa solo si justificas P e I como estimaciones del ejercicio. '
    'Propón restaurar en un entorno aislado, reaplicar las rectificaciones posteriores al respaldo '
    'y verificar que ninguna quede revertida antes de habilitar el servicio.'
)
