import os
from unittest import TestCase
from unittest.mock import patch
from web_app import app

class ApplicationTests(TestCase):
    def setUp(self):
        self.client=app.test_client()

    def test_home_has_only_risk_workflow(self):
        page=self.client.get('/').data.decode()
        for expected in ('risk-form','risk-objective','GESTITEL'):
            self.assertIn(expected,page)
        for removed in ('risk-context','risk-source','risk-method','risk-example','page-audit','page-chat','page-agent'):
            self.assertNotIn(removed,page)
        with self.client.get('/static/risk.js') as response:
            self.assertEqual(response.status_code,200)

    def test_ec2_demo_uses_the_pims_scenario(self):
        page = self.client.get('/').get_data(as_text=True)
        self.assertIn('contacto estudiantil', page)
        self.assertIn('B.1.3.7', page)
        self.assertNotIn('registro_id 72', page)

    def test_removed_endpoints_and_task_types(self):
        for path in ('/api/audit','/api/chat','/api/report'):
            self.assertEqual(self.client.post(path,json={}).status_code,404)
        for task in ('auditoria','consulta','gestitel'):
            self.assertEqual(self.client.post('/api/agent/runs',json={'tarea':task,'objetivo':'Revisar'}).status_code,400)

    def test_manual_context_and_methodology_rejected_at_all_levels(self):
        for extra in ({'contexto':'Texto'}, {'fuente':'manual'}, {'metodologia':{}}, {'fuente':'gestitel','contexto':'Texto'}):
            result=self.client.post('/api/agent/runs',json={'objetivo':'Revisar riesgos','riesgos':extra})
            self.assertEqual(result.status_code,400)
        self.assertEqual(self.client.post('/api/agent/runs',json={'objetivo':'Revisar','contexto':'Texto'}).status_code,400)

    def test_cross_origin_and_configuration(self):
        self.assertEqual(self.client.post('/api/agent/runs',json={},headers={'Origin':'https://otro.example'}).status_code,403)
        with patch.dict(os.environ, {'RISK_AI_PROVIDER': 'groq', 'GROQ_API_KEY': ''}):
            self.assertEqual(self.client.post('/api/agent/runs',json={'objetivo':'Revisar riesgos'}).status_code,400)

    def test_status_and_contract(self):
        status=self.client.get('/api/status').json
        self.assertEqual(status['agente'],'riesgos')
        self.assertNotIn('demo',status)
        contract=self.client.get('/api/risks/contract').json
        self.assertEqual(contract['fuente'],'gestitel')
        self.assertNotIn('metodologia_ejemplo',contract)

    def test_configuration_status_does_not_load_document_diagnostics(self):
        with patch.dict(os.environ, {'RISK_AI_PROVIDER': 'groq', 'GROQ_API_KEY': 'test-key'}):
            with patch('src.priv_audit.rag_loader.diagnostico_documentos') as diagnostics:
                status = self.client.get('/api/status?detalle=0').json
        self.assertEqual(set(status), {'ai_ready', 'ai_provider', 'ai_issue', 'gestitel_ready', 'modelo'})
        diagnostics.assert_not_called()

    def test_codex_can_start_risk_run_without_model_keys(self):
        with patch.dict(os.environ, {'RISK_AI_PROVIDER': 'codex', 'GESTITEL_USERNAME': 'test',
                                     'GESTITEL_PASSWORD': 'test', 'GROQ_API_KEY': '',
                                     'GEMINI_API_KEY': '', 'OPENAI_API_KEY': '', 'CODEX_MODEL': 'modelo-de-prueba'}):
            with patch('src.priv_audit.codex_provider.codex_configuration_error', return_value=None):
                status = self.client.get('/api/status?detalle=0').json
                self.assertTrue(status['ai_ready'])
                self.assertEqual(status['ai_provider'], 'codex')
                self.assertEqual(status['modelo'], 'modelo-de-prueba')
                with patch('src.priv_audit.jobs.runs.start', return_value='codex-run') as start:
                    result = self.client.post('/api/agent/runs', json={'objetivo': 'Revisar riesgos'})
                    self.assertEqual(result.status_code, 202)
                    start.assert_called_once()

    def test_antigravity_can_start_risk_run_without_model_keys(self):
        with patch.dict(os.environ, {'RISK_AI_PROVIDER': 'agy', 'GESTITEL_USERNAME': 'test',
                                     'GESTITEL_PASSWORD': 'test', 'GROQ_API_KEY': '',
                                     'GEMINI_API_KEY': '', 'OPENAI_API_KEY': '',
                                     'ANTIGRAVITY_MODEL': 'modelo-agy-prueba'}):
            with patch('src.priv_audit.antigravity_provider.antigravity_configuration_error', return_value=None):
                status = self.client.get('/api/status?detalle=0').json
                self.assertTrue(status['ai_ready'])
                self.assertEqual(status['ai_provider'], 'antigravity')
                self.assertEqual(status['modelo'], 'modelo-agy-prueba')
                with patch('src.priv_audit.jobs.runs.start', return_value='agy-run') as start:
                    result = self.client.post('/api/agent/runs', json={'objetivo': 'Revisar riesgos'})
                    self.assertEqual(result.status_code, 202)
                    start.assert_called_once()
