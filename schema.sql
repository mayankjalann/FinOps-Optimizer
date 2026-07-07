-- 🔴 Core SQL (SQLite Syntax)

-- 1. Core Organization
CREATE TABLE Provider (
    Provider_ID VARCHAR(10) PRIMARY KEY,
    Name VARCHAR(50) NOT NULL,
    Support_Tier VARCHAR(20)
);

CREATE TABLE Team (
    Team_ID VARCHAR(10) PRIMARY KEY,
    Name VARCHAR(50) NOT NULL,
    Department VARCHAR(50) NOT NULL
);

CREATE TABLE User (
    User_ID VARCHAR(10) PRIMARY KEY,
    Name VARCHAR(50) NOT NULL,
    Email VARCHAR(100) UNIQUE NOT NULL,
    System_Role VARCHAR(20) NOT NULL
);

CREATE TABLE User_Team (
    User_ID VARCHAR(10),
    Team_ID VARCHAR(10),
    PRIMARY KEY (User_ID, Team_ID),
    FOREIGN KEY (User_ID) REFERENCES User(User_ID),
    FOREIGN KEY (Team_ID) REFERENCES Team(Team_ID)
);

CREATE TABLE Cloud_Account (
    Account_ID VARCHAR(20) PRIMARY KEY,
    Provider_ID VARCHAR(10) NOT NULL,
    Team_ID VARCHAR(10) NOT NULL,
    Account_Alias VARCHAR(50),
    FOREIGN KEY (Provider_ID) REFERENCES Provider(Provider_ID),
    FOREIGN KEY (Team_ID) REFERENCES Team(Team_ID)
);

-- 2. Infrastructure & Tags
CREATE TABLE Resource_Type (
    Type_ID VARCHAR(10) PRIMARY KEY,
    Category VARCHAR(50) NOT NULL,
    Service_Name VARCHAR(50) NOT NULL
);

CREATE TABLE Resource (
    Resource_ID VARCHAR(20) PRIMARY KEY,
    Account_ID VARCHAR(20) NOT NULL,
    Type_ID VARCHAR(10) NOT NULL,
    Region VARCHAR(50) NOT NULL,
    Status VARCHAR(20) NOT NULL,
    Created_Date DATE NOT NULL,
    FOREIGN KEY (Account_ID) REFERENCES Cloud_Account(Account_ID),
    FOREIGN KEY (Type_ID) REFERENCES Resource_Type(Type_ID)
);

CREATE TABLE Tag (
    Tag_ID VARCHAR(10) PRIMARY KEY,
    Tag_Key VARCHAR(50) NOT NULL,
    Tag_Value VARCHAR(50) NOT NULL
);

CREATE TABLE Resource_Tag (
    Resource_ID VARCHAR(20),
    Tag_ID VARCHAR(10),
    PRIMARY KEY (Resource_ID, Tag_ID),
    FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID),
    FOREIGN KEY (Tag_ID) REFERENCES Tag(Tag_ID)
);

-- 3. Financials, Metrics, and Insights
CREATE TABLE Budget (
    Budget_ID VARCHAR(15) PRIMARY KEY,
    Team_ID VARCHAR(10) NOT NULL,
    Month_Year VARCHAR(7) NOT NULL, 
    Allocated_Amount DECIMAL(12, 2) NOT NULL,
    FOREIGN KEY (Team_ID) REFERENCES Team(Team_ID)
);

CREATE TABLE Billing_Log (
    Log_ID INTEGER PRIMARY KEY AUTOINCREMENT,
    Resource_ID VARCHAR(20) NOT NULL,
    Log_Date DATE NOT NULL,
    Daily_Cost DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
);

CREATE TABLE Utilization_Metric (
    Metric_ID INTEGER PRIMARY KEY AUTOINCREMENT,
    Resource_ID VARCHAR(20) NOT NULL,
    Log_Date DATE NOT NULL,
    Avg_CPU DECIMAL(5, 2) NOT NULL,
    Avg_RAM DECIMAL(5, 2) NOT NULL,
    FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
);

CREATE TABLE Cost_Alert (
    Alert_ID INTEGER PRIMARY KEY AUTOINCREMENT,
    Resource_ID VARCHAR(20) NOT NULL,
    Alert_Date DATE NOT NULL,
    Message VARCHAR(255) NOT NULL,
    Severity VARCHAR(20) NOT NULL,
    Is_Resolved VARCHAR(5) NOT NULL DEFAULT 'No',
    FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
);

CREATE TABLE Recommendation (
    Rec_ID INTEGER PRIMARY KEY AUTOINCREMENT,
    Resource_ID VARCHAR(20) NOT NULL,
    Description VARCHAR(255) NOT NULL,
    Est_Monthly_Savings DECIMAL(10, 2) NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
);

-- ==========================================
-- 🔴 TRIGGER: trg_check_waste
-- ==========================================
-- SQLite completely supports Triggers! 
CREATE TRIGGER trg_check_waste
AFTER INSERT ON Billing_Log
FOR EACH ROW
WHEN NEW.Daily_Cost > 50.00
BEGIN
    INSERT INTO Cost_Alert (Resource_ID, Alert_Date, Message, Severity)
    SELECT NEW.Resource_ID, NEW.Log_Date, 'High Cost, Low CPU Waste Detected', 'High'
    FROM Utilization_Metric
    WHERE Resource_ID = NEW.Resource_ID AND Log_Date = NEW.Log_Date AND Avg_CPU < 5.00;
END;
