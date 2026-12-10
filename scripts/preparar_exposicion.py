"""Verificación de exposición: no modifica GESTITEL ni muestra credenciales."""
import json
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT))
from dotenv import load_dotenv
from pypdf import PdfReader
from src.priv_audit.gestitel import GestitelClient, configured
from src.priv_audit.providers import risk_provider, risk_provider_error


def main():
    load_dotenv(ROOT/'.env')
    provider = risk_provider()
    provider_error = risk_provider_error(provider)
    checks = dict(
        proveedor_ia=provider, ia_configurada=provider_error is None, estado_ia=provider_error,
        gestitel_configurado=configured(),
    )
    material = ROOT / 'docs/entrega_ec2'
    for name in ('presentacion_20min.pdf', 'guion_20min.pdf', 'caso_respaldo_20min.pdf'):
        pdf = material / name
        checks[name] = len(PdfReader(pdf).pages) if pdf.is_file() else 0
    checks['normas_pendientes']=[] if (ROOT/'ISOS/ISO-IEC-27701-2025-OCR.pdf').is_file() else ['ISO/IEC 27701:2025 con OCR']
    checks['recursos']={}
    if configured():
        client=GestitelClient()
        for module in ('assets','processes','evaluation-matrices'):
            try:
                r=client.read(module,risk=True)
                checks['recursos'][module]=dict(total=r['total'],consultado_en=r['consultado_en'])
            except ValueError as exc:
                checks['recursos'][module]=dict(error=str(exc))
    print(json.dumps(checks,ensure_ascii=False,indent=2))
    required = ('ia_configurada', 'gestitel_configurado', 'presentacion_20min.pdf',
                'guion_20min.pdf', 'caso_respaldo_20min.pdf')
    ready = all(checks[key] for key in required) and not checks['normas_pendientes']
    return 0 if ready and checks['recursos'].get('assets', {}).get('total', 0) > 0 else 1

if __name__=='__main__':raise SystemExit(main())
