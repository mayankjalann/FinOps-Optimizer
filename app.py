import sqlite3
import os
from datetime import datetime, timedelta

DB_FILE = 'finops.db'

# ──────────────────────────────────────────
# COLORS
# ──────────────────────────────────────────
class C:
    RED     = '\033[91m'
    GREEN   = '\033[92m'
    YELLOW  = '\033[93m'
    BLUE    = '\033[94m'
    CYAN    = '\033[96m'
    WHITE   = '\033[97m'
    BOLD    = '\033[1m'
    DIM     = '\033[2m'
    RESET   = '\033[0m'

def red(s):    return f"{C.RED}{s}{C.RESET}"
def green(s):  return f"{C.GREEN}{s}{C.RESET}"
def yellow(s): return f"{C.YELLOW}{s}{C.RESET}"
def cyan(s):   return f"{C.CYAN}{s}{C.RESET}"
def bold(s):   return f"{C.BOLD}{s}{C.RESET}"
def dim(s):    return f"{C.DIM}{s}{C.RESET}"

def get_db_connection():
    return sqlite3.connect(DB_FILE)

# ──────────────────────────────────────────
# DASHBOARD
# ──────────────────────────────────────────
def print_dashboard():
    if not os.path.exists(DB_FILE):
        return
    try:
        conn = get_db_connection()
        cursor = conn.cursor()

        cursor.execute("SELECT COUNT(*) FROM Resource")
        total_resources = cursor.fetchone()[0]

        cursor.execute("SELECT COUNT(*) FROM Cost_Alert WHERE Is_Resolved = 'No'")
        open_alerts = cursor.fetchone()[0]

        cursor.execute("SELECT COUNT(*) FROM Recommendation WHERE Status = 'Pending'")
        pending_recs = cursor.fetchone()[0]

        cursor.execute("SELECT ROUND(SUM(Est_Monthly_Savings), 2) FROM Recommendation WHERE Status = 'Pending'")
        savings = cursor.fetchone()[0] or 0.00

        cursor.execute("SELECT ROUND(SUM(Daily_Cost), 2) FROM Billing_Log")
        total_billed = cursor.fetchone()[0] or 0.00

        conn.close()

        alert_color = red if open_alerts > 0 else green
        rec_color   = yellow if pending_recs > 0 else green
        save_color  = yellow if savings > 0 else green

        print(f"\n{C.BOLD}{'─'*50}{C.RESET}")
        print(f"  ☁️  {bold('FINOPS CLOUD OPTIMIZER')}  |  {dim(datetime.now().strftime('%Y-%m-%d %H:%M'))}")
        print(f"{C.BOLD}{'─'*50}{C.RESET}")
        print(f"  {'Total Resources':<25} {cyan(str(total_resources))}")
        print(f"  {'Total Billed (all time)':<25} {cyan(f'${total_billed:,.2f}')}")
        print(f"  {'Open Alerts':<25} {alert_color(f'{open_alerts}  🚨' if open_alerts > 0 else str(open_alerts))}")
        print(f"  {'Pending Recommendations':<25} {rec_color(f'{pending_recs}  ⚠️' if pending_recs > 0 else str(pending_recs))}")
        print(f"  {'Est. Monthly Waste':<25} {save_color(f'${savings:,.2f}')}")
        print(f"{C.BOLD}{'─'*50}{C.RESET}")

    except Exception:
        pass  # DB not set up yet, skip dashboard silently

# ──────────────────────────────────────────
# QUERY RUNNER
# ──────────────────────────────────────────
def run_query(query_title, query, emoji="📊"):
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute(query)
    rows = cursor.fetchall()
    columns = [desc[0] for desc in cursor.description] if cursor.description else []

    print(f"\n{C.BOLD}{emoji}  {query_title}{C.RESET}")
    print("─" * 60)

    if not rows:
        print(green("  ✅ No results found — system looks healthy!"))
    else:
        # Column widths
        col_widths = [max(len(str(col)), max((len(str(row[i])) for row in rows), default=0)) for i, col in enumerate(columns)]

        # Header
        header = "  " + "  |  ".join(str(col).ljust(col_widths[i]) for i, col in enumerate(columns))
        print(cyan(header))
        print("  " + "─" * (sum(col_widths) + 5 * len(col_widths)))

        # Rows
        for row in rows:
            line = "  " + "  |  ".join(str(item).ljust(col_widths[i]) for i, item in enumerate(row))
            # Highlight zombie/waste rows in red
            if any(keyword in str(row).lower() for keyword in ['zombie', '2.1', 'high']):
                print(red(line))
            else:
                print(line)

    print("─" * 60)
    print(dim(f"  {len(rows)} row(s) returned"))
    cursor.close()
    conn.close()

# ──────────────────────────────────────────
# DATABASE SETUP
# ──────────────────────────────────────────
def setup_database():
    print(f"\n{bold('⚙️  DATABASE SETUP')}")
    print("─" * 60)

    if os.path.exists(DB_FILE):
        confirm = input(yellow("  ⚠️  Database already exists. Recreate? (y/n): "))
        if confirm.lower() != 'y':
            print(dim("  Setup cancelled."))
            return
        os.remove(DB_FILE)

    conn = get_db_connection()
    cursor = conn.cursor()

    print(dim("  → Loading schema.sql..."))
    with open('schema.sql', 'r') as f:
        cursor.executescript(f.read())

    print(dim("  → Loading seed.sql..."))
    with open('seed.sql', 'r') as f:
        cursor.executescript(f.read())

    conn.commit()
    print(green("  ✅ Base tables, trigger created!"))

    print(dim("  → Generating 60 days of billing & utilization data..."))
    start_date = datetime(2024, 3, 1)

    resources = [
        # (Resource_ID, avg_cpu, avg_ram, daily_cost, label)
        ('R-1001', 75.5, 60.0, 120.00, 'Healthy'),
        ('R-1002', 40.0, 80.0,  45.00, 'Healthy'),
        ('R-1003', 88.0, 72.0, 200.00, 'Healthy'),
        ('R-1004',  2.1,  5.0,  60.00, '🧟 ZOMBIE'),
        ('R-1005',  1.5,  3.0,  80.00, '🧟 ZOMBIE'),
        ('R-1006', 55.0, 45.0,  35.00, 'Healthy'),
    ]

    for i in range(60):
        current_date = (start_date + timedelta(days=i)).strftime('%Y-%m-%d')
        for res in resources:
            rid, cpu, ram, cost, _ = res
            cursor.execute(
                "INSERT INTO Utilization_Metric (Resource_ID, Log_Date, Avg_CPU, Avg_RAM) VALUES (?, ?, ?, ?)",
                (rid, current_date, cpu, ram)
            )
            cursor.execute(
                "INSERT INTO Billing_Log (Resource_ID, Log_Date, Daily_Cost) VALUES (?, ?, ?)",
                (rid, current_date, cost)
            )

    conn.commit()
    conn.close()

    # Summary table
    print(f"\n  {'Resource':<10} {'Type':<12} {'Daily Cost':<12} {'Avg CPU':<10} {'Status'}")
    print("  " + "─" * 55)
    for res in resources:
        rid, cpu, ram, cost, label = res
        color = red if 'ZOMBIE' in label else green
        print(color(f"  {rid:<10} {'EC2/RDS':<12} ${cost:<11.2f} {cpu:<10.1f} {label}"))

    print(f"\n{green('  ✅ Database fully initialized — 60 days × 6 resources = 360 rows each table!')}")
    print("─" * 60)

# ──────────────────────────────────────────
# QUERIES
# ──────────────────────────────────────────
def q1_zombie_servers():
    run_query("Q1: Zombie Server Report (CPU < 5%)", """
        SELECT t.Name as Team_Name, r.Resource_ID,
               ROUND(SUM(b.Daily_Cost), 2) AS Total_Wasted_Cost,
               ROUND(AVG(u.Avg_CPU), 2) AS Average_CPU_Pct
        FROM Resource r
        JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
        JOIN Team t ON ca.Team_ID = t.Team_ID
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
        JOIN Utilization_Metric u ON r.Resource_ID = u.Resource_ID AND b.Log_Date = u.Log_Date
        GROUP BY t.Name, r.Resource_ID
        HAVING AVG(u.Avg_CPU) < 5.0
        ORDER BY Total_Wasted_Cost DESC;
    """, "🧟")

def q2_team_budget():
    run_query("Q2: Team Budget vs Actual Spend", """
        SELECT t.Name AS Team, bg.Month_Year,
               bg.Allocated_Amount AS Budget,
               ROUND(SUM(b.Daily_Cost), 2) AS Actual_Spend,
               ROUND(SUM(b.Daily_Cost) - bg.Allocated_Amount, 2) AS Over_Under_Budget
        FROM Team t
        JOIN Budget bg ON t.Team_ID = bg.Team_ID
        JOIN Cloud_Account ca ON t.Team_ID = ca.Team_ID
        JOIN Resource r ON ca.Account_ID = r.Account_ID
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
            AND strftime('%Y-%m', b.Log_Date) = bg.Month_Year
        GROUP BY t.Name, bg.Month_Year, bg.Allocated_Amount;
    """, "💰")

def q3_cost_by_env():
    run_query("Q3: Cost by Environment Tag", """
        SELECT tg.Tag_Value AS Environment,
               ROUND(SUM(b.Daily_Cost), 2) AS Total_Cost
        FROM Tag tg
        JOIN Resource_Tag rt ON tg.Tag_ID = rt.Tag_ID
        JOIN Billing_Log b ON rt.Resource_ID = b.Resource_ID
        WHERE tg.Tag_Key = 'Environment'
        GROUP BY tg.Tag_Value
        ORDER BY Total_Cost DESC;
    """, "🌍")

def q4_monthly_trend():
    run_query("Q4: Monthly Cost Trend per Team", """
        SELECT t.Name AS Team,
               strftime('%Y-%m', b.Log_Date) AS Month,
               ROUND(SUM(b.Daily_Cost), 2) AS Monthly_Cost
        FROM Team t
        JOIN Cloud_Account ca ON t.Team_ID = ca.Team_ID
        JOIN Resource r ON ca.Account_ID = r.Account_ID
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
        GROUP BY t.Name, strftime('%Y-%m', b.Log_Date)
        ORDER BY Month, Monthly_Cost DESC;
    """, "📈")

def q5_top_expensive():
    run_query("Q5: Top 5 Most Expensive Resources", """
        SELECT r.Resource_ID, rt.Service_Name,
               ROUND(SUM(b.Daily_Cost), 2) AS Total_Cost
        FROM Resource r
        JOIN Resource_Type rt ON r.Type_ID = rt.Type_ID
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
        GROUP BY r.Resource_ID, rt.Service_Name
        ORDER BY Total_Cost DESC
        LIMIT 5;
    """, "💸")

def q6_zero_utilization():
    run_query("Q6: Near-Zero Utilization Last 7 Days (CPU < 1%)", """
        SELECT r.Resource_ID, ca.Account_Alias,
               ROUND(AVG(u.Avg_CPU), 2) AS Weekly_Avg_CPU
        FROM Resource r
        JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
        JOIN Utilization_Metric u ON r.Resource_ID = u.Resource_ID
        WHERE u.Log_Date >= date('now', '-7 day')
        GROUP BY r.Resource_ID, ca.Account_Alias
        HAVING AVG(u.Avg_CPU) < 1.0;
    """, "💤")

def q7_cost_by_type():
    run_query("Q7: Cost per Resource Type", """
        SELECT rt.Category, rt.Service_Name,
               ROUND(SUM(b.Daily_Cost), 2) AS Total_Spend
        FROM Resource_Type rt
        JOIN Resource r ON rt.Type_ID = r.Type_ID
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
        GROUP BY rt.Category, rt.Service_Name
        ORDER BY Total_Spend DESC;
    """, "🗂️")

def q8_open_alerts():
    run_query("Q8: Open Alerts (Auto-generated by Trigger)", """
        SELECT Alert_ID, Resource_ID, Alert_Date, Message, Severity
        FROM Cost_Alert
        WHERE Is_Resolved = 'No'
        ORDER BY Alert_Date DESC
        LIMIT 20;
    """, "🚨")

def run_weekly_waste_procedure(cpu_threshold=5.00):
    print(f"\n{bold('⚙️  STORED PROCEDURE: GenerateWasteAlerts()')}")
    print("─" * 60)
    print(dim(f"  → Scanning last 7 days for resources with CPU < {cpu_threshold}%..."))

    conn = get_db_connection()
    cursor = conn.cursor()

    query = f"""
        INSERT INTO Recommendation (Resource_ID, Description, Est_Monthly_Savings)
        SELECT
            r.Resource_ID,
            'Downsize or terminate. CPU avg < {cpu_threshold}%',
            ROUND(SUM(b.Daily_Cost) * 4, 2)
        FROM Resource r
        JOIN Billing_Log b ON r.Resource_ID = b.Resource_ID
        JOIN Utilization_Metric u ON r.Resource_ID = u.Resource_ID
            AND b.Log_Date = u.Log_Date
        WHERE b.Log_Date >= date('now', '-7 day')
        AND r.Resource_ID NOT IN (
            SELECT Resource_ID FROM Recommendation WHERE Status = 'Pending'
        )
        GROUP BY r.Resource_ID
        HAVING AVG(u.Avg_CPU) < {cpu_threshold};
    """
    cursor.execute(query)
    affected = cursor.rowcount
    conn.commit()
    cursor.close()
    conn.close()

    if affected > 0:
        print(yellow(f"  ⚠️  {affected} new recommendation(s) generated!"))
        print(dim("  → Run [10] to view them, [11] for total savings."))
    else:
        print(green("  ✅ No new waste found — or recommendations already exist."))
    print("─" * 60)

def q9_active_recommendations():
    run_query("Q9: Active Recommendations (Ordered by Savings)", """
        SELECT re.Resource_ID, t.Name AS Team_Name,
               re.Description,
               ROUND(re.Est_Monthly_Savings, 2) AS Est_Monthly_Savings,
               re.Status
        FROM Recommendation re
        JOIN Resource r ON re.Resource_ID = r.Resource_ID
        JOIN Cloud_Account ca ON r.Account_ID = ca.Account_ID
        JOIN Team t ON ca.Team_ID = t.Team_ID
        WHERE re.Status = 'Pending'
        ORDER BY re.Est_Monthly_Savings DESC;
    """, "📋")

def q10_total_savings():
    run_query("Q10: Total Potential Monthly Savings", """
        SELECT COUNT(*) AS Total_Recommendations,
               ROUND(SUM(Est_Monthly_Savings), 2) AS Total_Potential_Savings_USD
        FROM Recommendation
        WHERE Status = 'Pending';
    """, "💵")

# ──────────────────────────────────────────
# MENU
# ──────────────────────────────────────────
MENU = [
    ("─── SETUP ───────────────────────────────", None),
    (" 0", "Initialize / Reset Database",          setup_database),
    ("─── ANALYTICAL QUERIES ──────────────────", None),
    (" 1", "🧟  Zombie Server Report",              q1_zombie_servers),
    (" 2", "💰  Team Budget vs Actual Spend",       q2_team_budget),
    (" 3", "🌍  Cost by Environment Tag",           q3_cost_by_env),
    (" 4", "📈  Monthly Cost Trend per Team",       q4_monthly_trend),
    (" 5", "💸  Top 5 Most Expensive Resources",    q5_top_expensive),
    (" 6", "💤  Near-Zero Utilization (7 Days)",    q6_zero_utilization),
    (" 7", "🗂️   Cost per Resource Type",            q7_cost_by_type),
    (" 8", "🚨  Open Alerts (from Trigger)",        q8_open_alerts),
    ("─── INTELLIGENCE LAYER ──────────────────", None),
    (" 9", "⚙️   Run Stored Procedure (Gen Recs)",  run_weekly_waste_procedure),
    ("10", "📋  Active Recommendations",            q9_active_recommendations),
    ("11", "💵  Total Potential Savings",           q10_total_savings),
    ("─── ─────────────────────────────────────", None),
    ("12", "Exit",                                  None),
]

def print_menu():
    print(f"\n{'─'*50}")
    print(f"  ☁️  {bold('CLOUD FINOPS OPTIMIZER')}  v1.0")
    print(f"{'─'*50}")
    for item in MENU:
        if item[1] is None:
            print(dim(f"  {item[0]}"))
        else:
            key, label, _ = item
            print(f"  [{cyan(key)}] {label}")
    print(f"{'─'*50}")

def main():
    os.system('clear' if os.name == 'posix' else 'cls')
    print(bold(cyan("""
   _____ _       ____                 
  |  ___(_)_ __ / __ \\ _ __  ___     
  | |_  | | '_ \\ |  | | '_ \\/ __|    
  |  _| | | | | \\ |__| | |_) \\__ \\   
  |_|   |_|_| |_|\\____/| .__/|___/   
                        |_|           
  Cloud Financial Operations Tracker  
    """)))

    dispatch = {item[0].strip(): item[2] for item in MENU if item[1] is not None and item[2] is not None}

    while True:
        print_dashboard()
        print_menu()
        choice = input(f"  {bold('Select')} (0-12): ").strip()

        if choice == '12':
            print(green("\n  👋 Goodbye!\n"))
            break
        elif choice in dispatch:
            dispatch[choice]()
            input(dim("\n  Press Enter to continue..."))
        else:
            print(red("  ❌ Invalid option. Try again."))

if __name__ == "__main__":
    main()