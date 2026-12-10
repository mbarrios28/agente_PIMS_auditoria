# Exposición técnica PIMS — Grupo 1

- [Diapositivas de 15 minutos](presentacion_20min.pdf) y [fuente editable](presentacion_20min.typ).
- [Guion de 15 minutos para cuatro integrantes](guion_20min.pdf) y [fuente editable](guion_20min.typ).
- [Informe de respaldo](caso_respaldo_20min.pdf), generado con Codex y datos simulados.
- [Alcance normativo](alcance_normativo.md).

El caso analiza cómo una restauración puede revertir una rectificación de datos personales.
La ficha EC2 identifica el activo y el tratamiento de correos estudiantiles es ficticio.
El respaldo muestra el mismo riesgo con datos simulados y referencias a A.1.3.7 y B.1.3.7
de ISO/IEC 27701:2025.

## Ensayo

Desde la raíz, ejecuta `python scripts/preparar_exposicion.py` con las credenciales de lectura
y el proveedor de IA configurados. La opción **Usar caso EC2** carga el mismo caso que
`python scripts/ensayo_ec2.py`. El ensayo consulta GESTITEL y usa cuota de IA. Durante la exposición
se puede abrir el PDF de respaldo si la evaluación en vivo se demora.

## Regenerar los PDF de exposición

```bash
typst compile docs/entrega_ec2/presentacion_20min.typ
typst compile docs/entrega_ec2/guion_20min.typ
```
