/* =====================================================
   HR Analytics Project - Full SQL Script (SQL Server)
   Raw table: dbo.HR_Employee  (imported from CSV, all columns nvarchar)
   Run each section separately (select + F5). Keep GO lines.
   ===================================================== */

USE HR_Analytics;
GO

/* ---------- 1. Raw check ---------- */
SELECT COUNT(*) AS TotalRows FROM dbo.HR_Employee;   -- 2145
GO

/* ---------- 2. Clean copy (never touch the raw table) ---------- */
IF OBJECT_ID('dbo.HR_Clean') IS NOT NULL DROP TABLE dbo.HR_Clean;
SELECT * INTO dbo.HR_Clean FROM dbo.HR_Employee;
GO

/* ---------- 3. Remove duplicates ---------- */
WITH cte AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY EmployeeID ORDER BY (SELECT NULL)) AS rn
    FROM dbo.HR_Clean
)
DELETE FROM cte WHERE rn > 1;
GO
SELECT COUNT(*) AS RowsAfterDedupe FROM dbo.HR_Clean;  -- 2100
GO

/* ---------- 4. Trim spaces ---------- */
UPDATE dbo.HR_Clean
SET FullName = TRIM(FullName), Gender = TRIM(Gender),
    Department = TRIM(Department), City = TRIM(City);
GO

/* ---------- 5. Proper-case names (two-word names) ---------- */
UPDATE h
SET FullName = UPPER(LEFT(t.f,1)) + LOWER(SUBSTRING(t.f,2,50)) + ' ' +
               UPPER(LEFT(t.l,1)) + LOWER(SUBSTRING(t.l,2,50))
FROM dbo.HR_Clean h
CROSS APPLY (SELECT TRIM(h.FullName) AS n) a
CROSS APPLY (SELECT LEFT(a.n, CHARINDEX(' ',a.n)-1) AS f,
                    SUBSTRING(a.n, CHARINDEX(' ',a.n)+1, 100) AS l) t
WHERE CHARINDEX(' ', a.n) > 0;
GO

/* ---------- 6. Department ---------- */
UPDATE dbo.HR_Clean
SET Department = CASE
    WHEN UPPER(Department) IN ('SALES','SLAES') THEN 'Sales'
    WHEN UPPER(Department) IN ('HR','HUMAN RESOURCES','HUMAN RESOURCE') THEN 'Human Resources'
    WHEN UPPER(Department) IN ('IT','I.T.','INFORMATION TECHNOLOGY') THEN 'IT'
    WHEN UPPER(Department) IN ('FINANCE','FINANACE') THEN 'Finance'
    WHEN UPPER(Department) IN ('MARKETING','MKTG') THEN 'Marketing'
    WHEN UPPER(Department) IN ('OPERATIONS','OPS') THEN 'Operations'
    ELSE Department END;
GO

/* ---------- 7. Gender ---------- */
UPDATE dbo.HR_Clean
SET Gender = CASE
    WHEN UPPER(Gender) IN ('M','MALE','MLE') THEN 'Male'
    WHEN UPPER(Gender) IN ('F','FEMALE','FEMAL') THEN 'Female'
    ELSE Gender END;
GO

/* ---------- 8. Attrition, OverTime, City ---------- */
UPDATE dbo.HR_Clean
SET Attrition = CASE
    WHEN UPPER(TRIM(Attrition)) IN ('YES','Y','1') THEN 'Yes'
    WHEN UPPER(TRIM(Attrition)) IN ('NO','N','0')  THEN 'No'
    ELSE Attrition END,
    OverTime = CASE
    WHEN UPPER(TRIM(OverTime)) IN ('YES','Y','1') THEN 'Yes'
    WHEN UPPER(TRIM(OverTime)) IN ('NO','N','0')  THEN 'No'
    ELSE OverTime END,
    City = CASE
    WHEN UPPER(TRIM(City)) IN ('BANGALORE','BENGALURU') THEN 'Bengaluru'
    WHEN UPPER(TRIM(City)) IN ('GURGAON','GURUGRAM')    THEN 'Gurugram'
    ELSE UPPER(LEFT(TRIM(City),1)) + LOWER(SUBSTRING(TRIM(City),2,50)) END
WHERE City IS NOT NULL;
GO

/* ---------- 9. MonthlyIncome -> number ---------- */
ALTER TABLE dbo.HR_Clean ADD MonthlyIncomeNum INT;
GO
UPDATE dbo.HR_Clean
SET MonthlyIncomeNum = TRY_CAST(
        NULLIF(REPLACE(REPLACE(REPLACE(TRIM(MonthlyIncome),'Rs.',''),',',''),' ',''), '') AS INT);
UPDATE dbo.HR_Clean
SET MonthlyIncomeNum = NULL
WHERE MonthlyIncomeNum <= 0 OR MonthlyIncomeNum > 1000000;
GO

/* ---------- 10. Date parser function ---------- */
CREATE OR ALTER FUNCTION dbo.fn_ParseDate (@s NVARCHAR(50))
RETURNS DATE
AS
BEGIN
    SET @s = NULLIF(TRIM(@s), '');
    RETURN CASE
        WHEN @s LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN TRY_CONVERT(DATE, @s, 23)
        WHEN @s LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN TRY_CONVERT(DATE, @s, 105)
        WHEN @s LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' THEN TRY_CONVERT(DATE, @s, 103)
        WHEN @s LIKE '[0-9][0-9] [A-Za-z][A-Za-z][A-Za-z] [0-9][0-9][0-9][0-9]' THEN TRY_CONVERT(DATE, @s, 106)
        ELSE NULL
    END;
END;
GO

ALTER TABLE dbo.HR_Clean ADD
    DateOfBirth_C DATE, DateOfJoining_C DATE,
    DateOfLeaving_C DATE, LastPromotionDate_C DATE;
GO
UPDATE dbo.HR_Clean
SET DateOfBirth_C       = dbo.fn_ParseDate(DateOfBirth),
    DateOfJoining_C     = dbo.fn_ParseDate(DateOfJoining),
    DateOfLeaving_C     = dbo.fn_ParseDate(DateOfLeaving),
    LastPromotionDate_C = dbo.fn_ParseDate(LastPromotionDate);
GO

/* ---------- 11. Logical date errors ---------- */
UPDATE dbo.HR_Clean SET DateOfLeaving_C = NULL WHERE DateOfLeaving_C < DateOfJoining_C;
UPDATE dbo.HR_Clean SET DateOfLeaving_C = NULL WHERE Attrition = 'No' AND DateOfLeaving_C IS NOT NULL;
UPDATE dbo.HR_Clean SET DateOfBirth_C = NULL
WHERE DateOfBirth_C IS NOT NULL
  AND DATEDIFF(YEAR, DateOfBirth_C, GETDATE()) NOT BETWEEN 18 AND 65;
GO

/* ---------- 12. Number columns ---------- */
ALTER TABLE dbo.HR_Clean ADD
    JobSatisfaction_C INT, PerformanceRating_C INT, YearsOfExperience_C INT;
GO
UPDATE dbo.HR_Clean
SET JobSatisfaction_C   = TRY_CAST(NULLIF(TRIM(JobSatisfaction),'')   AS INT),
    PerformanceRating_C = TRY_CAST(NULLIF(TRIM(PerformanceRating),'') AS INT),
    YearsOfExperience_C = TRY_CAST(NULLIF(TRIM(YearsOfExperience),'') AS INT);
UPDATE dbo.HR_Clean SET JobSatisfaction_C   = NULL WHERE JobSatisfaction_C   NOT BETWEEN 1 AND 4;
UPDATE dbo.HR_Clean SET PerformanceRating_C = NULL WHERE PerformanceRating_C NOT BETWEEN 1 AND 5;
UPDATE dbo.HR_Clean SET YearsOfExperience_C = NULL WHERE YearsOfExperience_C NOT BETWEEN 0 AND 45;
GO

/* ---------- 13. Other text columns ---------- */
UPDATE dbo.HR_Clean
SET EducationLevel = NULLIF(NULLIF(NULLIF(TRIM(EducationLevel),''),'NULL'),'NA'),
    MaritalStatus  = NULLIF(NULLIF(NULLIF(TRIM(MaritalStatus),''),'NULL'),'NA'),
    ManagerName    = NULLIF(NULLIF(NULLIF(TRIM(ManagerName),''),'NULL'),'NA');
UPDATE dbo.HR_Clean
SET EducationLevel = CASE
    WHEN UPPER(EducationLevel) IN ('BACHELORS','BACHELOR''S') THEN 'Bachelor''s'
    WHEN UPPER(EducationLevel) IN ('MASTERS','MASTER''S')     THEN 'Master''s'
    ELSE EducationLevel END;
GO

/* ---------- 14. View for Power BI ---------- */
CREATE OR ALTER VIEW dbo.vw_HR_Dashboard AS
SELECT
    EmployeeID, FullName, Gender, Department, JobRole, City,
    COALESCE(EducationLevel, 'Unknown') AS EducationLevel,
    COALESCE(MaritalStatus,  'Unknown') AS MaritalStatus,
    COALESCE(ManagerName,    'Unknown') AS ManagerName,
    OverTime, Attrition,
    CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END AS AttritionFlag,
    DateOfBirth_C       AS DateOfBirth,
    DateOfJoining_C     AS DateOfJoining,
    DateOfLeaving_C     AS DateOfLeaving,
    LastPromotionDate_C AS LastPromotionDate,
    MonthlyIncomeNum    AS MonthlyIncome,
    JobSatisfaction_C   AS JobSatisfaction,
    PerformanceRating_C AS PerformanceRating,
    YearsOfExperience_C AS YearsOfExperience
FROM dbo.HR_Clean;
GO

SELECT COUNT(*) AS Rows_In_View, COUNT(DISTINCT EmployeeID) AS UniqueIDs FROM dbo.vw_HR_Dashboard;
GO

/* ---------- 15. Analysis queries ---------- */
SELECT COUNT(*) AS Total, SUM(AttritionFlag) AS LeftCount,
       CAST(100.0*SUM(AttritionFlag)/COUNT(*) AS DECIMAL(5,2)) AS AttritionPct
FROM dbo.vw_HR_Dashboard;

SELECT Department, COUNT(*) AS Total, SUM(AttritionFlag) AS LeftCount,
       CAST(100.0*SUM(AttritionFlag)/COUNT(*) AS DECIMAL(5,2)) AS AttritionPct
FROM dbo.vw_HR_Dashboard GROUP BY Department ORDER BY AttritionPct DESC;

SELECT OverTime, COUNT(*) AS Total,
       CAST(100.0*SUM(AttritionFlag)/COUNT(*) AS DECIMAL(5,2)) AS AttritionPct
FROM dbo.vw_HR_Dashboard GROUP BY OverTime;
