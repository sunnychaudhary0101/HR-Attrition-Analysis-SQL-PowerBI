# HR-Attrition-Analysis-SQL-PowerBI
HR attrition analysis using SQL Server and Power BI

# Employee Attrition Analysis | SQL Server + Power BI

Employee Attrition Analysis | SQL Server + Power BI

An end-to-end HR analytics project: messy employee data is cleaned in SQL Server and turned into an interactive Power BI dashboard that shows who is leaving, when, and why.

Note: The dataset is synthetic and was created for practice. It contains no real employee information.

Business question

Why are employees leaving, and which groups are most at risk?

Dataset
2,145 raw records, 19 columns: EmployeeID, FullName, Gender, DateOfBirth, DateOfJoining, DateOfLeaving, Department, JobRole, City, EducationLevel, MaritalStatus, ManagerName, MonthlyIncome, OverTime, JobSatisfaction, PerformanceRating, YearsOfExperience, LastPromotionDate, Attrition
Deliberately unclean, to practise real-world cleaning: duplicates, mixed date formats, inconsistent text, NULL/NA/blank values, salary stored as text (Rs. 43,700), impossible values, and logical errors
Tools

SQL Server (SSMS) · Power BI Desktop · DAX · Power Query

Step 1: Data cleaning in SQL Server

Full script: HR_Analytics_Full_Script.sql

Problem	Fix
Raw data safety	Imported CSV into HR_Employee and left it untouched; worked on a copy, HR_Clean
45 duplicate records	ROW_NUMBER() OVER (PARTITION BY EmployeeID) + DELETE (2,145 to 2,100 rows)
Spaces and mixed case	TRIM, UPPER, LOWER
Inconsistent labels (Sales/sales/Slaes, M/Male, Y/Yes/1)	CASE WHEN standardisation
Salary as text (Rs. 43,700)	REPLACE + TRY_CAST to INT; negatives and outliers set to NULL
4 different date formats	Custom function fn_ParseDate using TRY_CONVERT
Leaving date before joining date, impossible birth dates, leaving date with Attrition = No	Set to NULL with validation rules
Out-of-range ratings (0, 9, -1)	Restricted to valid ranges, else NULL
Reporting layer	Created view vw_HR_Dashboard with clean column names
Step 2: Dashboard in Power BI
Connected to SQL Server and loaded vw_HR_Dashboard (Import mode)
Calculated columns: Age, AgeGroup, TenureYears, TenureBand, IncomeBand
DAX measures: Total Employees, Employees Left, Active Employees, Attrition Rate %, Avg Monthly Income, OT Attrition %, Non-OT Attrition %, Avg Tenure
Records with missing salary were excluded, leaving 1,904 employees for analysis
2 pages: Overview and Deep Dive, with slicers for Department, Gender, OverTime and City
Custom theme: HR_Dashboard_Theme.json
Key insights (1,904 employees, 389 left)
Insight	Result
Overall attrition rate	20.4%
Overtime vs no overtime	31.2% vs 16.6%, nearly double
Tenure under 1 year vs 10+ years	42.9% vs 2.2%
Highest attrition department	Sales (25.4%), then Human Resources (22.4%)
Lowest attrition department	Marketing (17.0%)
Low vs high income band	24.1% vs 19.4%

Takeaway: Salary alone is not the main driver. Overtime workload and the first year of tenure matter far more.

Recommendations
Review and rebalance overtime, especially in Sales
Strengthen onboarding and mentoring in the first year
Run exit interviews in high-attrition departments to confirm the causes
Screenshots

Dashboard: Overview Overview

Dashboard: Deep Dive Deep Dive

Raw data (before cleaning) Raw data

Clean data (after cleaning) Clean data

Repository contents
File	Description
HR_Employee_Data_Unclean.csv	Raw, messy dataset
HR_Analytics_Full_Script.sql	All SQL: cleaning, view, analysis queries
HR_Attrition_Dashboard.pbix	Power BI dashboard
How to reproduce
Create a database HR_Analytics in SQL Server

AUTHOR: Sunny Chaudhary/ Linkdin(https://www.linkedin.com/in/sunny-chaudhary-3668a7353/)

Import the CSV as table dbo.HR_Employee (all columns as nvarchar(50))
Run HR_Analytics_Full_Script.sql section by section
Open the .pbix file and point the data source to your SQL Server

Author:
