-- ==========================================
-- FINOPS OPTIMIZER - SEED DATA
-- Realistic cloud infrastructure simulation
-- ==========================================

-- ==========================================
-- PROVIDERS
-- ==========================================
INSERT INTO Provider (Provider_ID, Name, Support_Tier) VALUES 
('P001', 'Amazon Web Services', 'Enterprise'),
('P002', 'Google Cloud Platform', 'Business'),
('P003', 'Microsoft Azure', 'Developer');

-- ==========================================
-- TEAMS (5 real engineering teams)
-- ==========================================
INSERT INTO Team (Team_ID, Name, Department) VALUES 
('T001', 'Backend Payments', 'Engineering'),
('T002', 'Data Engineering', 'Data & Analytics'),
('T003', 'DevOps & Infra', 'Infrastructure'),
('T004', 'Frontend & Web', 'Engineering'),
('T005', 'ML & AI Research', 'Data & Analytics');

-- ==========================================
-- USERS (8 engineers across teams)
-- ==========================================
INSERT INTO "User" (User_ID, Name, Email, System_Role) VALUES 
('U001', 'Priya Sharma',    'priya@finops.co',   'Admin'),
('U002', 'Rahul Mehta',     'rahul@finops.co',   'Engineer'),
('U003', 'Sneha Joshi',     'sneha@finops.co',   'Engineer'),
('U004', 'Arjun Nair',      'arjun@finops.co',   'Data Scientist'),
('U005', 'Kavita Reddy',    'kavita@finops.co',  'Data Scientist'),
('U006', 'Dev Patel',       'dev@finops.co',     'DevOps'),
('U007', 'Ananya Singh',    'ananya@finops.co',  'Engineer'),
('U008', 'Rohan Gupta',     'rohan@finops.co',   'ML Engineer');

-- ==========================================
-- USER-TEAM ASSIGNMENTS (M:N)
-- ==========================================
INSERT INTO User_Team (User_ID, Team_ID) VALUES 
('U001', 'T001'),
('U002', 'T001'),
('U003', 'T001'),
('U004', 'T002'),
('U005', 'T002'),
('U005', 'T005'),
('U006', 'T003'),
('U007', 'T004'),
('U008', 'T005'),
('U001', 'T003');  -- Admin is also on DevOps team

-- ==========================================
-- CLOUD ACCOUNTS (one per team per provider)
-- ==========================================
INSERT INTO Cloud_Account (Account_ID, Provider_ID, Team_ID, Account_Alias) VALUES 
('ACC-AWS-PAY',   'P001', 'T001', 'aws-backend-payments-prod'),
('ACC-AWS-PAY-T', 'P001', 'T001', 'aws-backend-payments-test'),
('ACC-AWS-DATA',  'P001', 'T002', 'aws-data-engineering-prod'),
('ACC-AWS-OPS',   'P001', 'T003', 'aws-devops-infra-prod'),
('ACC-GCP-ML',    'P002', 'T005', 'gcp-ml-research-prod'),
('ACC-GCP-DATA',  'P002', 'T002', 'gcp-bigquery-analytics'),
('ACC-AZ-WEB',    'P003', 'T004', 'azure-frontend-web-prod');

-- ==========================================
-- RESOURCE TYPES
-- ==========================================
INSERT INTO Resource_Type (Type_ID, Category, Service_Name) VALUES 
('RT-01', 'Compute',  'EC2 Instance'),
('RT-02', 'Database', 'RDS PostgreSQL'),
('RT-03', 'Storage',  'S3 Bucket'),
('RT-04', 'Compute',  'GCP Compute Engine'),
('RT-05', 'Database', 'GCP BigQuery'),
('RT-06', 'Compute',  'Azure VM'),
('RT-07', 'Database', 'Azure SQL Database'),
('RT-08', 'Compute',  'EC2 GPU Instance'),
('RT-09', 'Network',  'AWS Load Balancer'),
('RT-10', 'Cache',    'AWS ElastiCache Redis');

-- ==========================================
-- RESOURCES (12 real-sounding resources)
-- Includes healthy + zombie servers
-- ==========================================
INSERT INTO Resource (Resource_ID, Account_ID, Type_ID, Region, Status, Created_Date) VALUES
-- Backend Payments (healthy + 1 zombie)
('R-1001', 'ACC-AWS-PAY',   'RT-01', 'ap-south-1',   'Running', '2024-01-10'),  -- prod payments API
('R-1002', 'ACC-AWS-PAY',   'RT-02', 'ap-south-1',   'Running', '2024-01-10'),  -- prod postgres DB
('R-1003', 'ACC-AWS-PAY',   'RT-10', 'ap-south-1',   'Running', '2024-01-15'),  -- redis cache
('R-1004', 'ACC-AWS-PAY-T', 'RT-01', 'ap-south-1',   'Running', '2024-02-01'),  -- 🧟 ZOMBIE: test server nobody shut down

-- Data Engineering (healthy + 1 zombie)  
('R-1005', 'ACC-AWS-DATA',  'RT-01', 'us-east-1',    'Running', '2024-01-20'),  -- data pipeline EC2
('R-1006', 'ACC-GCP-DATA',  'RT-05', 'us-central1',  'Running', '2024-01-20'),  -- bigquery
('R-1007', 'ACC-AWS-DATA',  'RT-02', 'us-east-1',    'Running', '2024-02-05'),  -- 🧟 ZOMBIE: old staging DB

-- DevOps Infra
('R-1008', 'ACC-AWS-OPS',   'RT-09', 'ap-south-1',   'Running', '2024-01-05'),  -- load balancer
('R-1009', 'ACC-AWS-OPS',   'RT-03', 'us-east-1',    'Running', '2024-01-05'),  -- S3 backup storage

-- ML Research (1 zombie GPU — very expensive waste!)
('R-1010', 'ACC-GCP-ML',    'RT-08', 'us-central1',  'Running', '2024-02-15'),  -- 🧟 ZOMBIE: GPU left on after training
('R-1011', 'ACC-GCP-ML',    'RT-04', 'us-central1',  'Running', '2024-03-01'),  -- active ML training

-- Frontend
('R-1012', 'ACC-AZ-WEB',    'RT-06', 'eastus',       'Running', '2024-01-25');  -- azure web VM

-- ==========================================
-- TAGS
-- ==========================================
INSERT INTO Tag (Tag_ID, Tag_Key, Tag_Value) VALUES 
('TAG-01', 'Environment', 'Production'),
('TAG-02', 'Environment', 'Testing'),
('TAG-03', 'Environment', 'Staging'),
('TAG-04', 'Project',     'payments-api'),
('TAG-05', 'Project',     'ml-pipeline'),
('TAG-06', 'Project',     'data-warehouse'),
('TAG-07', 'Project',     'web-frontend'),
('TAG-08', 'CostCenter',  'CC-ENG-001'),
('TAG-09', 'CostCenter',  'CC-DATA-002'),
('TAG-10', 'Owner',       'backend-team'),
('TAG-11', 'Owner',       'data-team'),
('TAG-12', 'Owner',       'ml-team');

-- ==========================================
-- RESOURCE TAGS (M:N)
-- ==========================================
INSERT INTO Resource_Tag (Resource_ID, Tag_ID) VALUES
('R-1001', 'TAG-01'), ('R-1001', 'TAG-04'), ('R-1001', 'TAG-08'), ('R-1001', 'TAG-10'),
('R-1002', 'TAG-01'), ('R-1002', 'TAG-04'), ('R-1002', 'TAG-10'),
('R-1003', 'TAG-01'), ('R-1003', 'TAG-08'),
('R-1004', 'TAG-02'), ('R-1004', 'TAG-10'),  -- zombie in testing env
('R-1005', 'TAG-01'), ('R-1005', 'TAG-06'), ('R-1005', 'TAG-09'), ('R-1005', 'TAG-11'),
('R-1006', 'TAG-01'), ('R-1006', 'TAG-06'), ('R-1006', 'TAG-11'),
('R-1007', 'TAG-03'), ('R-1007', 'TAG-11'),  -- zombie in staging
('R-1008', 'TAG-01'), ('R-1008', 'TAG-08'),
('R-1009', 'TAG-01'), ('R-1009', 'TAG-08'),
('R-1010', 'TAG-02'), ('R-1010', 'TAG-05'), ('R-1010', 'TAG-12'),  -- zombie GPU in testing
('R-1011', 'TAG-01'), ('R-1011', 'TAG-05'), ('R-1011', 'TAG-12'),
('R-1012', 'TAG-01'), ('R-1012', 'TAG-07');

-- ==========================================
-- BUDGETS (5 teams × 2 months = 10 rows)
-- ==========================================
INSERT INTO Budget (Budget_ID, Team_ID, Month_Year, Allocated_Amount) VALUES
('B-T1-2024-03', 'T001', '2024-03', 8000.00),
('B-T1-2024-04', 'T001', '2024-04', 8000.00),
('B-T2-2024-03', 'T002', '2024-03', 6000.00),
('B-T2-2024-04', 'T002', '2024-04', 6000.00),
('B-T3-2024-03', 'T003', '2024-03', 4000.00),
('B-T3-2024-04', 'T003', '2024-04', 4000.00),
('B-T4-2024-03', 'T004', '2024-03', 3000.00),
('B-T4-2024-04', 'T004', '2024-04', 3000.00),
('B-T5-2024-03', 'T005', '2024-03', 9000.00),
('B-T5-2024-04', 'T005', '2024-04', 9000.00);