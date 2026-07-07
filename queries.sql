USE finops_db;

-- ==========================================
-- Q1: Zombie Server Report
-- (Finds servers with CPU < 5% over all time)
-- ==========================================
SELECT 
    t.Name as Team_Name,
    r.Resource_ID,
    SUM(b.Daily_Cost) AS Total_Wasted_Cost,
    AVG(u.AVG_CPU) AS Average_CPU
FROM RESOURCE r 
JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
JOIN Team t ON ca.Team_ID=t.Team_ID
JOIN Billing_Log b on r.Resource_ID = b.Resource_ID
JOIN Utilization_Metric u ON r.Resource_ID = u.Resource_ID AND b.Log_Date = u.Log_Date
GROUP BY t.Name, r.Resource_ID
HAVING AVG(u.Avg_CPU) < 5.0;

-- ==========================================
-- Q2: Team Budget vs Actual Spend
-- (Checks if teams are spending over their allocated budget)
-- ==========================================

-- ==========================================
-- Q2: Team Budget vs Actual Spend (CORRECTED)
-- ==========================================
SELECT 
    t.Name AS Team,
    bg.Month_Year,
    bg.Allocated_Amount AS Budget,
    SUM(b.Daily_Cost) AS Actual_Spend,
    (SUM(b.Daily_Cost) - bg.Allocated_Amount) AS Over_Under_Budget
FROM Team t
JOIN Budget bg ON t.Team_ID = bg.Team_ID
JOIN Cloud_Account ca ON t.Team_ID = ca.Team_ID
JOIN Resource r ON ca.Account_ID = r.Account_ID
-- 🚨 THIS IS THE FIX: Match the Log Date to the Budget Month!
JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID 
    AND DATE_FORMAT(b.Log_Date, '%Y-%m') = bg.Month_Year 
GROUP BY t.Name, bg.Month_Year, bg.Allocated_Amount;


-- ==========================================
-- Q3: Cost by Environment Tag
-- ==========================================

-- ==========================================
-- Q3: Cost by Environment Tag
-- ==========================================
SELECT 
    tg.Tag_Value AS Environment,
    SUM(b.Daily_Cost) AS Total_Cost
FROM Tag tg
JOIN Resource_Tag rt ON tg.Tag_ID = rt.Tag_ID
JOIN Billing_Log b ON rt.Resource_ID = b.Resource_ID
WHERE tg.Tag_Key = 'Environment'
GROUP BY tg.Tag_Value;

-- ==========================================
-- Q4: Monthly Cost Trend per Team
-- ==========================================


SELECT 
    t.Name AS Team,
    DATE_FORMAT(b.Log_Date, '%Y-%m') AS Month,
    SUM(b.Daily_Cost) AS Monthly_Cost
FROM Team t
JOIN Cloud_Account ca ON t.Team_ID = ca.Team_ID
JOIN Resource r ON ca.Account_ID = r.Account_ID
JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
GROUP BY t.Name, DATE_FORMAT(b.Log_Date, '%Y-%m')
ORDER BY Monthly_Cost DESC;

-- ==========================================
-- Q5: Top 5 Most Expensive Resources
-- ==========================================

-- ==========================================
-- Q5: Top 5 Most Expensive Resources
-- ==========================================
SELECT 
    r.Resource_ID,
    rt.Service_Name,
    SUM(b.Daily_Cost) AS Total_Cost
FROM Resource r
JOIN Resource_Type rt ON r.Type_ID = rt.Type_ID
JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
GROUP BY r.Resource_ID, rt.Service_Name
ORDER BY Total_Cost DESC
LIMIT 5;

-- Q6: Resources With Active Recommendations (Chronic Waste)
-- Shows resources flagged as chronically idle with calculated savings
SELECT 
    r.Resource_ID,
    ca.Account_Alias,
    AVG(u.Avg_CPU) AS Weekly_Avg_CPU
FROM Resource r
JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
JOIN Utilization_Metric u ON r.Resource_ID = u.Resource_ID
WHERE u.Log_Date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)
GROUP BY r.Resource_ID, ca.Account_Alias
HAVING AVG(u.Avg_CPU) < 1.0;
    

-- ==========================================
-- Q7: Cost per Resource Type
-- (How much are we spending on Databases vs Compute?)
-- ==========================================
SELECT
    rt.Category,
    rt.Service_Name,
    SUM(b.Daily_Cost) AS Total_Spend
FROM Resource_Type rt
JOIN Resource r ON rt.Type_ID = r.Type_ID
JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
GROUP BY rt.Category, rt.Service_Name;

-- ==========================================
-- Q8: Open Alerts Summary
-- (Shows all unresolved automated alerts from the Trigger)
-- ==========================================
SELECT 
    Alert_ID,
    Resource_ID,
    Alert_Date,
    Message,
    Severity
FROM Cost_Alert
WHERE Is_Resolved = 'No'
ORDER BY Alert_Date DESC;

-- ==========================================
-- Q9: Active Recommendations with Estimated Savings
-- (What are the top money-saving actions we should take right now?)
-- ==========================================
SELECT 
    r.Resource_ID,
    re.Description,
    re.Est_Monthly_Savings,
    re.Status,
    t.Name AS Team_Name
FROM Recommendation re
JOIN Resource r ON re.Resource_ID = r.Resource_ID
JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
JOIN Team t ON ca.Team_ID = t.Team_ID
WHERE re.Status = 'Pending'
ORDER BY re.Est_Monthly_Savings DESC;

-- ==========================================
-- Q10: Total Potential Savings on the Table
-- ==========================================
SELECT 
    COUNT(*) AS Total_Recommendations,
    SUM(Est_Monthly_Savings) AS Total_Potential_Savings
FROM Recommendation
WHERE Status = 'Pending';
