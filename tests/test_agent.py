"""Pruebas del agente único y utilidades de cliente simulado."""
import json
from time import monotonic
from ssl import SSLCertVerificationError
from types import SimpleNamespace
from unittest import TestCase
from unittest.mock import Mock, patch
from urllib.error import URLError
from src.priv_audit.agent import AgentError, RiskAgent
REASON = {'motivo': 'Comprobar evidencia antes de concluir.'}

def call(name, args):
    return SimpleNamespace(id='call_' + name, function=SimpleNamespace(name=name, arguments=json.dumps(args)),
                           model_dump=lambda: {'id': 'call_' + name, 'type': 'function',
                                               'function': {'name': name, 'arguments': json.dumps(args)}})


def response(tool):
    return SimpleNamespace(usage=SimpleNamespace(prompt_tokens=20, completion_tokens=10),
                           choices=[SimpleNamespace(message=SimpleNamespace(content=None, tool_calls=[tool]))])


class AgentScopeTests(TestCase):
    def test_only_risk_agent_is_available(self):
        for task in ('auditoria','consulta','gestitel'):
            with self.assertRaises(ValueError):
                RiskAgent(task=task)
        agent=RiskAgent()
        self.assertEqual([t['function']['name'] for t in agent.available_tools()], ['cargar_skill'])
        agent.execute('cargar_skill',dict(REASON,nombre='gestion_riesgos'))
        self.assertNotIn('calcular_riesgo',[t['function']['name'] for t in agent.available_tools()])
        for name in ('finalizar_consulta','inspeccionar_esquema','consultar_gestitel'):
            with self.assertRaises(ValueError):
                agent.execute(name, REASON)

    def test_manual_context_is_rejected_by_agent(self):
        for data in ({'fuente':'manual'},{'contexto':'No permitido'},{'metodologia':{}}):
            with self.assertRaises(ValueError):
                RiskAgent(risk_input=data)

    def test_untrusted_gestitel_certificate_closes_without_retry_or_proposal(self):
        load = response(call('cargar_skill', dict(REASON, nombre='gestion_riesgos')))
        prepare = response(call('preparar_contexto_riesgos', REASON))
        create = Mock(side_effect=[load, prepare, prepare, prepare])
        client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
        connector = Mock()
        connector.open.side_effect = URLError(SSLCertVerificationError('Datos internos de prueba'))
        agent = RiskAgent(client=client, objective='Ejecutar el caso PIMS')

        with patch.dict('os.environ', {'GESTITEL_USERNAME': 'demo', 'GESTITEL_PASSWORD': 'prueba'}), \
             patch('src.priv_audit.rag_loader.diagnostico_documentos', return_value=[]), \
             patch('src.priv_audit.gestitel.build_opener', return_value=connector):
            result = agent.run()

        self.assertEqual(result['estado_respuesta'], 'evidencia_insuficiente')
        self.assertEqual(result['riesgos'], [])
        self.assertEqual(result['alcance'], [])
        self.assertIn('certificado TLS', result['error_contexto'])
        self.assertNotIn('Datos internos', result['error_contexto'])
        self.assertEqual(create.call_count, 2)
        connector.open.assert_called_once()
        self.assertEqual(result['traza'][-1]['herramienta'], 'finalizar_riesgos')

    def test_evaluation_continues_beyond_the_previous_time_and_turn_limits(self):
        lookups = [
            response(call('buscar_documentos', dict(REASON, consulta=f'Consulta distinta {index}')))
            for index in range(20)
        ]
        finish = response(call('finalizar_riesgos', dict(
            REASON, estado='evidencia_insuficiente', riesgos=[], limitaciones=['Sin activos.'],
        )))
        create = Mock(side_effect=[*lookups, finish])
        client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
        agent = RiskAgent(client=client)
        agent.started = monotonic() - 600
        agent.execute('cargar_skill', dict(REASON, nombre='gestion_riesgos'))
        agent.risk.reads.append(dict(modulo='assets', fragmentos=[]))
        retriever = SimpleNamespace(chunks=[], recuperar=lambda *_args, **_kwargs: [])
        with patch('src.priv_audit.rag_loader.diagnostico_documentos', return_value=[]), \
             patch('src.priv_audit.agent.obtener_retriever', return_value=retriever):
            result = agent.run()
        self.assertEqual(result['estado_respuesta'], 'evidencia_insuficiente')
        self.assertEqual(result['turnos'], 21)
        self.assertEqual(result['solicitudes'], 21)

    def test_repeated_invalid_action_stops_even_if_model_changes_the_explanation(self):
        load = response(call('cargar_skill', dict(REASON, nombre='gestion_riesgos')))
        first = response(call('preparar_contexto_riesgos', dict(REASON, campo_invalido=True)))
        repeat = response(call('preparar_contexto_riesgos', dict(motivo='Reintentar preparación', campo_invalido=True)))
        create = Mock(side_effect=[load, first, repeat])
        client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))

        with patch('src.priv_audit.rag_loader.diagnostico_documentos', return_value=[]):
            with self.assertRaisesRegex(AgentError, 'repitió una respuesta inválida'):
                RiskAgent(client=client).run()
        self.assertEqual(create.call_count, 3)
