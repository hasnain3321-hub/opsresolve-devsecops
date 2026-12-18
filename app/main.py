import os
import sqlite3

from contextlib import asynccontextmanager, closing
from pathlib import Path
from typing import Literal

from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field, ConfigDict

DB_PATH = Path(
    os.getenv("OPSRESOLVE_DB", "data/opsresolve.db")
)

STATIC_DIR = Path(__file__).parent / "static"


def connect():
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH, timeout=10)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    with closing(connect()) as conn:
        with conn:
            conn.execute("""
                CREATE TABLE IF NOT EXISTS tickets (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    title TEXT NOT NULL,
                    department TEXT NOT NULL,
                    description TEXT NOT NULL,
                    priority TEXT NOT NULL
                        CHECK(priority IN (
                            'LOW', 'MEDIUM', 'HIGH'
                        )),
                    status TEXT NOT NULL DEFAULT 'OPEN'
                        CHECK(status IN (
                            'OPEN', 'RESOLVED'
                        )),
                    created_at TEXT NOT NULL
                        DEFAULT CURRENT_TIMESTAMP,
                    resolved_at TEXT
                )
            """)


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


app = FastAPI(
    title="OpsResolve",
    version="0.1.0",
    lifespan=lifespan,
    docs_url=None,
    redoc_url=None,
    openapi_url=None
)


class TicketCreate(BaseModel):
    model_config = ConfigDict(
        str_strip_whitespace=True,
        extra="forbid"
    )

    title: str = Field(
        min_length=3, max_length=100
    )

    department: Literal[
        "IT", "HR", "Finance",
        "Operations", "Administration"
    ]

    description: str = Field(
        min_length=5, max_length=500
    )

    priority: Literal[
        "LOW", "MEDIUM", "HIGH"
    ] = "MEDIUM"


@app.get("/api/health")
def health():
    with closing(connect()) as conn:
        conn.execute(
            "SELECT COUNT(*) FROM tickets"
        ).fetchone()

    return {
        "status": "healthy",
        "database": "connected",
        "application": "OpsResolve"
    }


@app.get("/api/tickets")
def list_tickets():
    with closing(connect()) as conn:
        rows = conn.execute("""
            SELECT * FROM tickets
            ORDER BY id DESC
            LIMIT 200
        """).fetchall()

    return [dict(row) for row in rows]


@app.post("/api/tickets", status_code=201)
def create_ticket(ticket: TicketCreate):
    with closing(connect()) as conn:
        with conn:
            cursor = conn.execute("""
                INSERT INTO tickets (
                    title, department,
                    description, priority
                )
                VALUES (?, ?, ?, ?)
            """, (
                ticket.title,
                ticket.department,
                ticket.description,
                ticket.priority
            ))

            row = conn.execute(
                "SELECT * FROM tickets WHERE id = ?",
                (cursor.lastrowid,)
            ).fetchone()

    return dict(row)


@app.patch("/api/tickets/{ticket_id}/resolve")
def resolve_ticket(ticket_id: int):
    with closing(connect()) as conn:
        with conn:
            cursor = conn.execute("""
                UPDATE tickets
                SET status = 'RESOLVED',
                    resolved_at = COALESCE(
                        resolved_at, CURRENT_TIMESTAMP
                    )
                WHERE id = ?
            """, (ticket_id,))

            if cursor.rowcount == 0:
                raise HTTPException(
                    status_code=404,
                    detail="Ticket not found"
                )

            row = conn.execute(
                "SELECT * FROM tickets WHERE id = ?",
                (ticket_id,)
            ).fetchone()

    return dict(row)


@app.get("/api/dashboard")
def dashboard():
    with closing(connect()) as conn:
        row = conn.execute("""
            SELECT
                COUNT(*) AS total,
                COALESCE(SUM(
                    status = 'OPEN'
                ), 0) AS open,
                COALESCE(SUM(
                    status = 'RESOLVED'
                ), 0) AS resolved,
                COALESCE(SUM(
                    priority = 'HIGH'
                    AND status = 'OPEN'
                ), 0) AS high_priority
            FROM tickets
        """).fetchone()

    return dict(row)


app.mount(
    "/static",
    StaticFiles(directory=STATIC_DIR),
    name="static"
)


@app.get("/", include_in_schema=False)
def home():
    return FileResponse(STATIC_DIR / "index.html")
