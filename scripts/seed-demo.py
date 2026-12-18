from contextlib import closing
from app.main import init_db, connect

init_db()

samples = [
    (
        "VPN connectivity issue",
        "IT",
        "Demo: Remote access unavailable.",
        "HIGH", "OPEN"
    ),
    (
        "Payroll software unavailable",
        "Finance",
        "Demo: Application cannot start.",
        "HIGH", "OPEN"
    ),
    (
        "Network printer configuration",
        "Administration",
        "Demo: Printer configuration completed.",
        "LOW", "RESOLVED"
    ),
    (
        "Email synchronization problem",
        "HR",
        "Demo: Email synchronization restored.",
        "MEDIUM", "RESOLVED"
    ),
    (
        "Warehouse WiFi interruption",
        "Operations",
        "Demo: Wireless connection unstable.",
        "HIGH", "OPEN"
    ),
    (
        "Software installation request",
        "IT",
        "Demo: Required software installed.",
        "LOW", "RESOLVED"
    ),
    (
        "Shared folder access",
        "Finance",
        "Demo: Access request pending.",
        "MEDIUM", "OPEN"
    ),
    (
        "Employee workstation setup",
        "HR",
        "Demo: Workstation configured.",
        "LOW", "RESOLVED"
    ),
    (
        "Browser configuration issue",
        "Administration",
        "Demo: Browser settings corrected.",
        "LOW", "RESOLVED"
    ),
    (
        "Internal portal access request",
        "Operations",
        "Demo: Access request under review.",
        "MEDIUM", "OPEN"
    ),
    (
        "Meeting room display issue",
        "Administration",
        "Demo: Display connection restored.",
        "LOW", "RESOLVED"
    ),
    (
        "Development tool configuration",
        "IT",
        "Demo: Development tools configured.",
        "MEDIUM", "RESOLVED"
    )
]

with closing(connect()) as conn:
    with conn:
        conn.execute("BEGIN IMMEDIATE")

        count = conn.execute(
            "SELECT COUNT(*) FROM tickets"
        ).fetchone()[0]

        if count:
            print("Database already populated.")
            print("Existing records preserved.")
        else:
            conn.executemany("""
                INSERT INTO tickets (
                    title, department,
                    description, priority, status,
                    resolved_at
                )
                VALUES (?, ?, ?, ?, ?,
                    CASE WHEN ? = 'RESOLVED'
                        THEN CURRENT_TIMESTAMP
                        ELSE NULL
                    END
                )
            """, [
                (*item, item[-1])
                for item in samples
            ])

            print("PASS: 12 demo incidents inserted")
