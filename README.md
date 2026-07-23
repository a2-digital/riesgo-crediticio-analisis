# 💳 Análisis de Riesgo Crediticio

**Autor:** Andrés Aranguren
Proyecto personal de análisis de datos — 2026

Modelo relacional en MySQL y dashboard en Power BI para evaluar si el grado de
riesgo que asigna una institución financiera (`loan_grade`, A–G) refleja el
comportamiento real de pago de sus clientes, e identificar oportunidades de
ajuste de precio por tipo de producto.

📊 **Dashboards publicados:** [Ver en Power BI](https://app.powerbi.com/view?r=eyJrIjoiMjY0MGIwMTUtM2Y1Yy00MDNjLWIzZGYtODM3NzIwNGZlY2MwIiwidCI6IjJlYzk4MWZiLTkyODMtNDNhMC05YTM5LTMzMzJmYzU0ZDc3NCIsImMiOjR9)

---

## 📘 Resumen ejecutivo

El análisis de 32,581 clientes muestra que:

- 🎯 El `loan_grade` asignado por la institución **está bien calibrado**: la
  tasa de default crece de forma casi perfectamente monótona de A (9.96%) a
  G (98.44%), sin anomalías.
- 💰 El **nivel de ingreso** es el factor de riesgo más determinante: clientes
  con ingresos menores a 40k tienen tasas de default de 37–42%, frente a
  8–18% en los rangos de mayor ingreso.
- ⚠️ **Consolidación de Deuda y Salud** combinan el riesgo de default más alto
  del portafolio (~26–29%) con la tasa de interés más baja (~9.8–9.9%) — el
  precio actual no compensa el riesgo real observado.

---

## 🎯 Pregunta de negocio

> ¿Qué combinación de nivel de ingreso, tipo de empleo y morosidad predice
> mejor el riesgo de default, y ese riesgo está bien reflejado en el
> `loan_grade` que ya asigna la institución?

> ¿Qué tipo de préstamo concentra mayor volumen de negocio, y cuáles de esos
> tipos combinan buen volumen con baja tasa de default y tasa de interés
> razonable?

---

## 🗃️ Dataset

- **Fuente:** [Credit Risk Dataset](https://www.kaggle.com/datasets/alexdister/credit-risk-dataset) (Kaggle, alexdister)
- **32,581 registros**, un préstamo por cliente
- Variables demográficas, de ingreso/empleo, características del préstamo,
  métricas de crédito (historial, morosidad, utilización) y ubicación

---

## 🏗️ Arquitectura de datos

Modelo relacional de **2 tablas en MySQL**, diseñado con base en evidencia
real de los datos (no supuestos):

| Tabla | Justificación |
|---|---|
| **Cliente** | Incluye datos del préstamo (relación 1:1 confirmada — 0 `client_id` duplicados en 32,581 filas) |
| **Ubicación** | Separada porque se repite fuertemente en los datos (solo 18 combinaciones únicas de país/estado/ciudad) |

### Proceso de carga (ETL)

1. Carga del CSV crudo a una **tabla staging**, sin restricciones.
2. Inserción de las 18 ubicaciones únicas en `Ubicacion` (vía `INSERT ... SELECT DISTINCT`).
3. **Auditoría con `LEFT JOIN`** entre staging y `Ubicacion` para confirmar 0
   clientes huérfanos antes de la inserción final.
4. Inserción definitiva a `Cliente` con `INNER JOIN`, ya con el `ubicacion_id`
   resuelto.
5. Verificación de conteos (staging = Cliente = 32,581).

Scripts SQL en [`/sql`](./sql).

---

## 📊 Dashboards (Power BI)

**1. Riesgo Crediticio: Perfil de Cliente y Calibración de Grado**
- Tarjetas KPI: tasa de default global, exposición en default, total de clientes
- Tabla de calor: tasa de default cruzando rango de ingreso × tipo de empleo
- Tasa de default por `loan_grade` (A–G)

**2. Oportunidades de Crecimiento y Portafolio de Producto**
- Concentración de capital por tipo de préstamo (`loan_intent`)
- Exposición financiera y tasa de default por propósito de crédito
- Bubble chart de posicionamiento: riesgo vs. tasa de interés vs. volumen

---

## 🔍 Hallazgos principales

- El `loan_grade` refleja bien el riesgo real: no se detectaron grados mal
  calibrados.
- El ingreso predice el riesgo con más fuerza que el tipo de empleo por sí solo.
- Consolidación de Deuda y Salud son candidatos claros a ajuste de tasa de
  interés o criterios de aprobación más estrictos.
- Educación es el tipo de préstamo con mayor volumen de capital solicitado.

---

## 🛠 Tecnologías

- **MySQL** — modelado relacional, ETL con staging y auditoría
- **Power BI** — modelado de datos, medidas DAX, visualización
- **DAX** — `Tasa Default`, `Exposición en Default`, columna calculada `Rango de Ingreso`

---

## 📂 Estructura del repositorio

```
riesgo-crediticio/
│
├── sql/
│   ├── 01_crear_tablas.sql        # Creación de Cliente y Ubicación
│   └── 02_carga_datos.sql         # Staging, auditoría e inserción final
│
├── dashboard/
│   └── riesgo_crediticio.pbix     # Archivo de Power BI
│
├── docs/
│   └── capturas/                  # Capturas de los dashboards
│
└── README.md
```

---

## 🚀 Cómo reproducir el proyecto

1. Crear la base de datos:
   ```sql
   CREATE DATABASE credit_risk_db;
   ```
2. Ejecutar `sql/01_crear_tablas.sql` para crear las tablas.
3. Ejecutar `sql/02_carga_datos.sql` para cargar y auditar los datos.
4. Abrir `dashboard/riesgo_crediticio.pbix` en Power BI Desktop y conectar
   con tu instancia de MySQL (usuario de solo lectura recomendado).

---

## 👨‍💻 Autor

**Andrés Aranguren** — Ingeniero de Sistemas, Analista de Datos Junior
[GitHub](https://github.com/a2-digital) · [Portafolio](https://a2-digital.github.io/portafolio-analista-datos/)
