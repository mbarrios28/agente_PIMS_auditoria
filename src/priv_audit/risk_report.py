"""PDF de una evaluación persistida, con referencias y revisiones locales."""
from io import BytesIO
from xml.sax.saxutils import escape
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer


def build_pdf(entry, reviews):
    output = BytesIO()
    styles = getSampleStyleSheet()
    styles['BodyText'].fontSize = 9
    styles['BodyText'].leading = 13
    styles['BodyText'].alignment = TA_LEFT
    story = []
    def paragraph(value, style='BodyText'):
        story.append(Paragraph(escape(str(value)).replace('\n', '<br/>'), styles[style]))
        story.append(Spacer(1, 5))
    paragraph('GESTITEL · Evaluación de riesgos', 'Title')
    paragraph(f"Ejecución: {entry['id']} · {entry['fecha']}")
    paragraph(entry['objetivo'])
    result = entry['resultado']
    paragraph(f"Resultado: {result['estado_respuesta']} · Contexto: GESTITEL")
    method = result.get('metodologia')
    if method:
        paragraph(f"Matriz: {method['nombre']} · Versión {method['version']} · Fórmula {method['formula']}")
    if result.get('deficiencias'):
        paragraph('Deficiencias recibidas para corroboración', 'Heading2')
        for deficiency in result['deficiencias']:
            status = 'Vinculada a una propuesta' if deficiency.get('vinculada_a_propuesta') else 'Pendiente de vincular'
            paragraph(f"{deficiency['id']} · {status} · {deficiency['descripcion']}")
    tracking = result.get('seguimiento_evaluaciones')
    if tracking:
        paragraph('Seguimiento de evaluaciones consultadas', 'Heading2')
        paragraph(f"Registros examinados: {tracking['registros_consultados']}")
        years = ', '.join(f'{year}: {count}' for year, count in sorted(tracking['fechas_verificacion_por_anio'].items()))
        paragraph('Fechas de verificación por año: ' + (years or 'ninguna registrada en la muestra'))
        paragraph(f"Sin fecha registrada: {len(tracking['sin_fecha_registrada'])}")
        paragraph(f"Fecha no disponible en la respuesta: {len(tracking['fecha_no_disponible'])}")
        effectiveness = ', '.join(
            f"{status.replace('_', ' ')}: {len(ids)}" for status, ids in tracking['eficacia_registrada'].items()
        )
        paragraph('Resultado de eficacia informado: ' + effectiveness)
    for risk in result['riesgos']:
        paragraph(f"{risk['activo']} — {risk['amenaza']}", 'Heading2')
        for field in ('vulnerabilidad', 'consecuencia', 'estrategia', 'responsable_propuesto', 'plazo_propuesto'):
            paragraph(f"{field.replace('_', ' ').capitalize()}: {risk[field]}")
        if risk.get('impacto_personas'):
            paragraph('Consecuencias para las personas: ' + risk['impacto_personas'])
        evaluation = risk.get('evaluacion')
        if evaluation:
            paragraph(f"Estimación propuesta: P={evaluation['probabilidad']} × I={evaluation['impacto']} = {evaluation['puntaje']} ({evaluation['nivel']})")
            paragraph(evaluation['justificacion_probabilidad'])
            paragraph(evaluation['justificacion_impacto'])
        for field in ('supuestos', 'informacion_faltante', 'acciones', 'evidencia_a_solicitar'):
            paragraph(field.replace('_', ' ').capitalize(), 'Heading3')
            for value in risk[field]:
                paragraph('• ' + value)
        if risk.get('directrices_tratamiento'):
            paragraph('Directrices propuestas para el tratamiento de datos', 'Heading3')
            for guideline in risk['directrices_tratamiento']:
                paragraph('• ' + guideline)
        if risk.get('plan_monitoreo'):
            paragraph('Plan de monitoreo propuesto', 'Heading3')
            for field, value in risk['plan_monitoreo'].items():
                paragraph(f"{field.replace('_', ' ').capitalize()}: {value}")
        paragraph('Referencias recuperadas', 'Heading3')
        for ref in risk['referencias'] + risk.get('controles', []):
            paragraph(ref['fuente'] + (f" · Página PDF {ref['pagina']}" if ref.get('pagina') else ''))
            paragraph(ref['cita'])
    paragraph('Alcance y limitaciones', 'Heading2')
    for item in result.get('alcance', []):
        paragraph(f"{item['modulo']} · página {item['pagina']} · búsqueda {item.get('busqueda') or 'sin filtro'} · {item['consultado_en']}")
    for value in result['limitaciones']:
        paragraph('• ' + value)
    paragraph('Revisión humana local', 'Heading2')
    if not reviews:
        paragraph('Pendiente de revisión.')
    for event in reviews:
        paragraph(f"{event['fecha']} · {event['reviewer']} · {event['decision']}")
        paragraph(event['comment'])
        paragraph('Huella de la evaluación: ' + event['result_hash'])
    if entry.get('publicaciones'):
        paragraph('Registro en GESTITEL', 'Heading2')
        paragraph('Las limitaciones anteriores corresponden a la evaluación; los envíos posteriores se muestran a continuación.')
        for publication in entry['publicaciones']:
            paragraph(f"{publication['created_at']} · {publication['mode']} · {publication['state']}")
            if publication.get('result'):
                paragraph(f"Riesgo remoto: {publication['result'].get('codigo') or publication['result']['id']}")
    paragraph('La revisión local no acepta riesgo residual ni guarda cambios en GESTITEL.')
    doc = SimpleDocTemplate(output, pagesize=A4, rightMargin=42, leftMargin=42, topMargin=42, bottomMargin=42)
    def footer(canvas, document):
        canvas.setFont('Helvetica', 8)
        canvas.setFillColor(colors.HexColor('#50606c'))
        canvas.drawString(42, 24, 'Grupo 1 · Agente de riesgos · Propuesta para revisión humana')
        canvas.drawRightString(A4[0]-42, 24, str(document.page))
    doc.build(story, onFirstPage=footer, onLaterPages=footer)
    return output.getvalue()
