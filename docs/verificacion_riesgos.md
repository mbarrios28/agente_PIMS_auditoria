# Verificación del agente de riesgos PIMS

Desde la raíz del proyecto, con el entorno de Python preparado:

```bash
python -m unittest discover -s tests
python scripts/verificar_iso_27701.py
python scripts/mostrar_skills.py
```

La suite comprueba el contrato HTTP, las herramientas del agente, la selección de fuentes,
la matriz, la trazabilidad de resultados y la revisión local. Las pruebas de publicación usan
un servicio simulado. El verificador de ISO revisa la integridad local y la cobertura estructural
de la copia original y su derivado OCR.

El [informe de respaldo de la demo PIMS](entrega_ec2/caso_respaldo_20min.pdf) se generó con una
ejecución de Codex usando datos operativos simulados. Cita ISO/IEC 27701:2025 y permite revisar
la asignación de severidad, los hechos citados y el criterio de eficacia.
