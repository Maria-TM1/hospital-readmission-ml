# Verificación local del baseline Python

Fecha: 2027-01-01

Se ejecutó el generador sintético y el baseline de regresión logística con división estratificada.

- Registros: 1.000
- Prevalencia de segunda visita en 30 días: 17,9 %
- ROC-AUC: 0,473
- PR-AUC: 0,181

Este resultado verifica que el pipeline se ejecuta. No representa rendimiento clínico. El ROC-AUC cercano a 0,5 es coherente con una cohorte sintética con señal débil.

La ejecución oficial reproducible queda definida en .github/workflows/python_baseline.yml.
