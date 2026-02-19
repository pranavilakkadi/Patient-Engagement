-- Create Database
DROP DATABASE IF EXISTS healthcare_db;
CREATE DATABASE IF NOT EXISTS healthcare_db;
USE healthcare_db;

-- Drop tables if they exist
DROP TABLE IF EXISTS lab_results;
DROP TABLE IF EXISTS engagement;
DROP TABLE IF EXISTS appointments;
DROP TABLE IF EXISTS patients;

-- Create PATIENTS table
CREATE TABLE patients (
    patient_id INT PRIMARY KEY,
    gender CHAR(1) NOT NULL,
    age INT NOT NULL,
    region VARCHAR(20) NOT NULL,
    signup_date DATE NOT NULL
);

-- Create APPOINTMENTS table
CREATE TABLE appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    scheduled_date DATE NOT NULL,
    attended_flag CHAR(1) NOT NULL,
    provider_type VARCHAR(20) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

-- Create ENGAGEMENT table
CREATE TABLE engagement (
    patient_id INT NOT NULL,
    engagement_date DATE NOT NULL,
    action_type VARCHAR(20) NOT NULL,
    action_count INT NOT NULL,
    PRIMARY KEY (patient_id, engagement_date, action_type),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

-- Create LAB_RESULTS table
CREATE TABLE lab_results (
    patient_id INT NOT NULL,
    lab_date DATE NOT NULL,
    test_type VARCHAR(20) NOT NULL,
    test_value VARCHAR(10) NOT NULL,
    diagnosis_flag VARCHAR(10) NOT NULL,
    PRIMARY KEY (patient_id, lab_date, test_type),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

-- Insert PATIENTS data
INSERT INTO patients (patient_id, gender, age, region, signup_date) VALUES
(1, 'M', 34, 'East', '2025-01-15'),
(2, 'F', 47, 'North', '2024-12-20'),
(3, 'M', 55, 'South', '2025-02-02'),
(4, 'F', 29, 'West', '2025-01-10'),
(5, 'F', 38, 'East', '2024-12-28'),
(6, 'M', 63, 'North', '2025-02-14'),
(7, 'M', 41, 'West', '2025-01-22'),
(8, 'F', 26, 'South', '2024-12-18'),
(9, 'M', 53, 'East', '2025-02-05'),
(10, 'F', 37, 'West', '2025-01-27');

-- Insert APPOINTMENTS data
INSERT INTO appointments (appointment_id, patient_id, scheduled_date, attended_flag, provider_type) VALUES
(101, 1, '2025-06-01', 'Y', 'GP'),
(102, 1, '2025-07-14', 'N', 'Specialist'),
(103, 2, '2025-06-10', 'Y', 'Therapist'),
(104, 3, '2025-06-15', 'Y', 'GP'),
(105, 3, '2025-07-02', 'Y', 'Specialist'),
(106, 4, '2025-06-03', 'Y', 'Therapist'),
(107, 4, '2025-07-19', 'N', 'GP'),
(108, 5, '2025-06-22', 'Y', 'GP'),
(109, 6, '2025-07-01', 'N', 'Therapist'),
(110, 7, '2025-06-29', 'Y', 'GP');

-- Insert ENGAGEMENT data
INSERT INTO engagement (patient_id, engagement_date, action_type, action_count) VALUES
(1, '2025-06-01', 'login', 2),
(1, '2025-06-03', 'article', 1),
(2, '2025-06-05', 'message', 3),
(3, '2025-06-02', 'login', 1),
(3, '2025-06-04', 'video', 2),
(4, '2025-06-07', 'login', 4),
(5, '2025-06-08', 'article', 1),
(6, '2025-06-09', 'login', 3),
(7, '2025-06-10', 'message', 2),
(8, '2025-06-11', 'login', 1);

-- Insert LAB_RESULTS data
INSERT INTO lab_results (patient_id, lab_date, test_type, test_value, diagnosis_flag) VALUES
(1, '2025-05-10', 'HbA1c', '5.8', 'Negative'),
(2, '2025-05-12', 'LDL', '180', 'Positive'),
(3, '2025-05-18', 'BP', '120/80', 'Negative'),
(4, '2025-05-22', 'Glucose', '95', 'Negative'),
(5, '2025-06-02', 'HbA1c', '6.2', 'Positive'),
(6, '2025-06-05', 'LDL', '190', 'Positive'),
(7, '2025-06-10', 'BP', '130/85', 'Negative'),
(8, '2025-06-15', 'Glucose', '110', 'Negative'),
(9, '2025-06-20', 'HbA1c', '5.9', 'Negative'),
(10, '2025-06-25', 'LDL', '175', 'Positive');

-- 1. Total active patients in the last 90 days (active = any engagement or appointment in that period).
SELECT COUNT(DISTINCT patient_id) AS active_patients
FROM (
  SELECT eng.patient_id
  FROM engagement eng
  WHERE eng.engagement_date >= CURDATE() - INTERVAL 90 DAY

  UNION

  SELECT appt.patient_id
  FROM appointments appt
  WHERE appt.scheduled_date >= CURDATE() - INTERVAL 90 DAY
) AS total;

-- 2. Appointment no-show rate by provider type.
SELECT
  provider_type,
  SUM(attended_flag = 'N') AS no_shows,
  COUNT(*) AS total_appointments,
  SUM(attended_flag = 'N') / COUNT(*) AS no_show_rate
FROM appointments
GROUP BY provider_type
ORDER BY provider_type;

-- 3. Average engagement (actions per user) for patients with ≥1 appointment in the last 30 days.
WITH cohort AS (
  SELECT DISTINCT patient_id
  FROM appointments
  WHERE scheduled_date BETWEEN (CURDATE() - INTERVAL 30 DAY) AND CURDATE()
),
recent_engagement AS (
  SELECT patient_id, SUM(action_count) AS total_action_count
  FROM engagement
  WHERE engagement_date BETWEEN (CURDATE() - INTERVAL 30 DAY) AND CURDATE()
  GROUP BY patient_id
)
SELECT AVG(COALESCE(e.total_action_count, 0)) AS avg_actions_per_user
FROM cohort c
LEFT JOIN recent_engagement e USING (patient_id);

-- 4. (Bonus) Top 10 patients with the longest average gap between signup date and first appointment.
WITH first_appt AS (
  SELECT patient_id, MIN(scheduled_date) AS first_appt_date
  FROM appointments
  GROUP BY patient_id
)
SELECT
  pat.patient_id,
  pat.signup_date,
  fa.first_appt_date,
  DATEDIFF(fa.first_appt_date, pat.signup_date) AS signup_to_first_visit_days
FROM patients pat
JOIN first_appt fa ON fa.patient_id = pat.patient_id
ORDER BY signup_to_first_visit_days DESC
LIMIT 10;