import json
import unittest
from unittest.mock import patch
from src.priv_audit.gestitel import GestitelClient

class GestitelTests(unittest.TestCase):
    @patch.dict('os.environ', {'GESTITEL_USERNAME':'demo', 'GESTITEL_PASSWORD':'secret'})
    @patch('src.priv_audit.gestitel._request')
    def test_allowlist_session_reuse_and_minimization(self, request):
        request.side_effect = [{'access':'token'}, {'count':1,'next':None,'results':[{'id':7,'evidence':'Acta', 'responsible':'Persona','created_by':8}]}, {'count':0,'next':None,'results':[]}]
        client = GestitelClient()
        with self.assertRaises(ValueError):client.read('users')
        request.assert_not_called()
        result = client.read('gap-requirements')
        text = result['fragmentos'][0]['texto']
        self.assertIn('Acta',text)
        self.assertNotIn('Persona',text)
        self.assertNotIn('created_by',text)
        self.assertTrue(result['fragmentos'][0]['consultado_en'])
        client.read('annex-a-controls')
        self.assertEqual(request.call_count,3)

    @patch.dict('os.environ', {'GESTITEL_USERNAME': 'demo', 'GESTITEL_PASSWORD': 'secret'})
    @patch('src.priv_audit.gestitel._request')
    def test_document_metadata_and_risk_verification_are_available_without_private_fields(self, request):
        request.side_effect = [
            {'access': 'token'},
            {'id': 12, 'code': 'POL-12', 'current_version': '2.00', 'status': 'V',
             'file': '/privado/politica.pdf', 'responsible': 'Persona'},
            {'count': 3, 'next': None, 'results': [
                {'id': 1, 'verification_date': '2025-06-01', 'is_effective': 'Y', 'verified_by': 'Persona'},
                {'id': 2, 'verification_date': None, 'is_effective': 'P'},
                {'id': 3, 'is_effective': 'Y'},
            ]},
        ]
        client = GestitelClient()
        document = client.read('documents', risk=True, record_id=12)
        self.assertEqual(json.loads(document['fragmentos'][0]['texto']),
                         {'id': 12, 'code': 'POL-12', 'current_version': '2.00', 'status': 'V'})
        self.assertEqual(document['fragmentos'][0]['tipo_fuente'], 'metadatos_documentales')
        evaluations = client.read('risk-evaluations', risk=True)['fragmentos']
        rows = [json.loads(chunk['texto']) for chunk in evaluations]
        self.assertEqual(rows[0]['verification_date'], '2025-06-01')
        self.assertNotIn('verified_by', rows[0])
        self.assertIsNone(rows[1]['verification_date'])
        self.assertNotIn('verification_date', rows[2])
