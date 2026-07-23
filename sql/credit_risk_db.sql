use credit_risk_db;
SET GLOBAL local_infile = 1;

-- =========================================================
-- Proyecto: Análisis de Riesgo Crediticio
-- Modelo: 2 tablas (Cliente+Préstamo fusionados 1:1, Ubicación separada)
-- =========================================================
DROP TABLE IF EXISTS Cliente;
DROP TABLE IF EXISTS Ubicacion;
DROP TABLE IF EXISTS staging_credit_risk;

CREATE TABLE Ubicacion (
    ubicacion_id        INT PRIMARY KEY AUTO_INCREMENT COMMENT 'ID interno autoincremental de la ubicación / Internal auto-increment location ID',
    country             VARCHAR(50) NOT NULL COMMENT 'País de residencia / Country of residence',
    state               VARCHAR(50) NOT NULL COMMENT 'Estado o Provincia / State or Province of residence',
    city                VARCHAR(50) NOT NULL COMMENT 'Ciudad de residencia / City of residence',
    city_latitude       DECIMAL(9,6) NOT NULL COMMENT 'Coordenada de latitud de la ciudad / Latitude coordinate of the city',
    city_longitude      DECIMAL(9,6) NOT NULL COMMENT 'Coordenada de longitud de la ciudad / Longitude coordinate of the city',
    -- Evita insertar la misma ciudad dos veces con distintas coordenadas
    UNIQUE (country, state, city)
) COMMENT='Tabla maestro de ubicaciones geográficas únicas / Master table for unique geographic locations';

CREATE TABLE Cliente (
    client_id                   VARCHAR(10) PRIMARY KEY COMMENT 'Identificador único del cliente / Unique identifier for each client',   -- ej. CUST_00001
    -- Demografía
    person_age                  SMALLINT NOT NULL COMMENT 'Edad del solicitante (años) / Age of the applicant (years)',
    gender                      VARCHAR(10) NOT NULL COMMENT 'Género del solicitante / Gender of applicant (Male/Female)',
    marital_status              VARCHAR(15) NOT NULL COMMENT 'Estado civil del solicitante / Marital status (Single/Married/etc.)',
    education_level             VARCHAR(20) NOT NULL COMMENT 'Nivel educativo alcanzado / Education level (High School/Bachelor/etc.)',
    -- Ingreso y empleo
    person_income               INT NOT NULL COMMENT 'Ingresos anuales del solicitante (USD) / Annual income of the applicant (USD)',
    person_emp_length           DECIMAL(4,1) NULL COMMENT 'Tiempo de empleo en años (valores nulos posibles) / Employment length in years (nulls possible)',        -- tiene 895 nulos: sin empleo o dato no reportado
    employment_type             VARCHAR(20) NOT NULL COMMENT 'Tipo de contrato de empleo / Employment contract type (Full-time/Part-time)',
    person_home_ownership       VARCHAR(10) NOT NULL COMMENT 'Estado de propiedad de la vivienda / Home ownership status (RENT/OWN/MORTGAGE)',
    -- Préstamo (1:1 con cliente en este dataset)
    loan_amnt                   INT NOT NULL COMMENT 'Monto total del préstamo solicitado (USD) / Requested loan amount (USD)',
    loan_intent                 VARCHAR(20) NOT NULL COMMENT 'Propósito o motivo del préstamo / Purpose of the loan (PERSONAL, MEDICAL, etc.)',
    loan_grade                  CHAR(1) NOT NULL COMMENT 'Calificación de riesgo asignada al préstamo / Credit grade assigned to the loan (A-G)',          -- A-G
    loan_int_rate               DECIMAL(5,2) NULL COMMENT 'Tasa de interés aplicable al préstamo (%) / Loan interest rate (%)',          -- tiene 3116 nulos: revisar causa antes de imputar
    loan_term_months            SMALLINT NOT NULL COMMENT 'Plazo de amortización del préstamo en meses / Loan term duration in months',
    loan_status                 TINYINT NOT NULL COMMENT 'Estado de impago del préstamo (0=al día, 1=en mora) / Loan repayment status (0=non-default, 1=default)',          -- 0 = no-default, 1 = default
    loan_percent_income         DECIMAL(5,4) NOT NULL COMMENT 'Porcentaje de los ingresos destinado al préstamo / Percentage of income allocated to loan repayment',
    loan_to_income_ratio        DECIMAL(6,4) NOT NULL COMMENT 'Relación préstamo frente a ingresos anuales / Ratio of requested loan amount to annual income',
    -- Métricas de crédito (1 valor por cliente)
    other_debt                  DECIMAL(12,2) NOT NULL COMMENT 'Monto total de otras deudas vigentes / Total amount of other active debts',
    debt_to_income_ratio        DECIMAL(6,4) NOT NULL COMMENT 'Relación deuda total frente a ingresos mensuales / Total debt-to-income ratio',
    open_accounts               SMALLINT NOT NULL COMMENT 'Número de cuentas financieras abiertas / Number of open financial accounts',
    credit_utilization_ratio    DECIMAL(5,4) NOT NULL COMMENT 'Porcentaje de saldo utilizado en líneas de crédito / Credit utilization ratio',
    cb_person_default_on_file   CHAR(1) NOT NULL COMMENT 'Historial previo de impagos registrados (Y/N) / Whether applicant has defaulted previously (Y/N)',     -- Y/N
    cb_person_cred_hist_length  SMALLINT NOT NULL COMMENT 'Años de antigüedad en el historial crediticio / Length of credit history in years',
    past_delinquencies          SMALLINT NOT NULL COMMENT 'Número de morosidades previas registradas / Number of past delinquencies recorded',
    -- Llave foránea
    ubicacion_id                INT NOT NULL COMMENT 'Llave foránea hacia la tabla Ubicacion / Foreign key pointing to Ubicacion table',
    FOREIGN KEY (ubicacion_id) REFERENCES Ubicacion(ubicacion_id)
) COMMENT='Información consolidada del cliente, métricas crediticias y del préstamo / Consolidated client, credit, and loan metrics';

-- =========================================================
-- 2. TABLA STAGING — misma forma que el CSV, todo en texto/plano,
--    sin llaves foráneas ni restricciones (es un "cajón de entrada")
-- =========================================================

CREATE TABLE staging_credit_risk (
    client_id                   VARCHAR(10),
    person_age                  SMALLINT,
    person_income               INT,
    person_home_ownership       VARCHAR(10),
    person_emp_length           DECIMAL(4,1) NULL,
    loan_intent                 VARCHAR(20),
    loan_grade                  CHAR(1),
    loan_amnt                   INT,
    loan_int_rate               DECIMAL(5,2) NULL,
    loan_status                 TINYINT,
    loan_percent_income         DECIMAL(5,4),
    cb_person_default_on_file   CHAR(1),
    cb_person_cred_hist_length  SMALLINT,
    gender                      VARCHAR(10),
    marital_status              VARCHAR(15),
    education_level             VARCHAR(20),
    country                     VARCHAR(50),
    state                       VARCHAR(50),
    city                        VARCHAR(50),
    city_latitude               DECIMAL(9,6),
    city_longitude              DECIMAL(9,6),
    employment_type             VARCHAR(20),
    loan_term_months            SMALLINT,
    loan_to_income_ratio        DECIMAL(6,4),
    other_debt                  DECIMAL(12,2),
    debt_to_income_ratio        DECIMAL(6,4),
    open_accounts               SMALLINT,
    credit_utilization_ratio    DECIMAL(5,4),
    past_delinquencies          SMALLINT
) COMMENT='Tabla temporal de entrada para carga masiva desde CSV / Raw staging table for CSV data ingestion';
 
-- =========================================================
-- 3. CARGAR EL CSV A LA TABLA STAGING
-- =========================================================
LOAD DATA LOCAL INFILE 'C:/Users/andri/Downloads/Credit Risk dataset/Credit Risk Data.csv'
INTO TABLE staging_credit_risk
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


-- =========================================================
-- 4. INSERTAR LAS UBICACIONES ÚNICAS PRIMERO 
-- =========================================================
INSERT INTO Ubicacion (country, state, city, city_latitude, city_longitude)
SELECT DISTINCT country, state, city, city_latitude, city_longitude
FROM staging_credit_risk;

-- =========================================================
-- 5. AUDITORÍA — confirmar que NINGÚN cliente se quedaría sin pareja
-- =========================================================
SELECT  s.client_id, s.country, s.state, s.city
FROM staging_credit_risk s
LEFT JOIN ubicacion u
    ON s.country = u.country AND s.state = u.state AND s.city = u.city
WHERE u.ubicacion_id IS NULL;

-- =========================================================
-- 5. INSERCIÓN FINAL A Cliente, ya con el ubicacion_id resuelto
-- =========================================================
INSERT INTO Cliente (
    client_id, person_age, gender, marital_status, education_level,
    person_income, person_emp_length, employment_type, person_home_ownership,
    loan_amnt, loan_intent, loan_grade, loan_int_rate, loan_term_months,
    loan_status, loan_percent_income, loan_to_income_ratio,
    other_debt, debt_to_income_ratio, open_accounts,
    credit_utilization_ratio, cb_person_default_on_file,
    cb_person_cred_hist_length, past_delinquencies, ubicacion_id
)
SELECT 
    s.client_id, s.person_age, s.gender, s.marital_status, s.education_level,
    s.person_income, s.person_emp_length, s.employment_type, s.person_home_ownership,
    s.loan_amnt, s.loan_intent, s.loan_grade, s.loan_int_rate, s.loan_term_months,
    s.loan_status, s.loan_percent_income, s.loan_to_income_ratio,
    s.other_debt, s.debt_to_income_ratio, s.open_accounts,
    s.credit_utilization_ratio, s.cb_person_default_on_file,
    s.cb_person_cred_hist_length, s.past_delinquencies, u.ubicacion_id
FROM staging_credit_risk s
INNER JOIN ubicacion u
    ON s.country = u.country AND s.state = u.state AND s.city = u.city;

-- =========================================================
-- 6. VERIFICACIÓN FINAL
-- =========================================================
SELECT COUNT(*) AS total_clientes FROM Cliente;
SELECT COUNT(*) AS total_staging FROM staging_credit_risk;
SELECT * FROM cliente;
SELECT * FROM ubicacion;