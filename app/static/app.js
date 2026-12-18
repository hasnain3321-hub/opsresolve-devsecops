"use strict";

const $ = id => document.getElementById(id);

let tickets = [];

const dialog = $("ticket-dialog");
const form = $("ticket-form");

$("today").textContent = new Date().toLocaleDateString(
    "en-GB",
    {
        weekday: "long",
        day: "numeric",
        month: "long",
        year: "numeric"
    }
);

$("theme-toggle").addEventListener("click", () => {
    const dark = document.body.classList.toggle("dark");

    $("theme-toggle").textContent =
        dark ? "Light mode" : "Dark mode";
});

$("new-ticket").addEventListener("click", () => {
    $("form-message").textContent = "";
    dialog.showModal();
});

$("close-dialog").addEventListener("click", () => {
    dialog.close();
});

async function request(path, options = {}) {
    const response = await fetch(path, options);

    if (!response.ok) {
        throw new Error(
            `API request failed: ${response.status}`
        );
    }

    return response.json();
}

function createCell(row, value) {
    const cell = document.createElement("td");

    cell.textContent = String(value);
    row.appendChild(cell);

    return cell;
}

function createPill(row, value) {
    const cell = createCell(row, "");
    const pill = document.createElement("span");

    pill.textContent = value;

    const allowed = [
        "HIGH", "MEDIUM", "LOW",
        "OPEN", "RESOLVED"
    ];

    pill.className = allowed.includes(value)
        ? `pill ${value}` : "pill";

    cell.appendChild(pill);
}

function renderTickets() {
    const search = $("search").value.toLowerCase();
    const status = $("status-filter").value;
    const priority = $("priority-filter").value;
    const department = $("department-filter").value;

    const filtered = tickets.filter(ticket => {
        const text = [
            ticket.title,
            ticket.department,
            ticket.id,
            ticket.description
        ].join(" ").toLowerCase();

        return text.includes(search)
            && (!status || ticket.status === status)
            && (!priority || ticket.priority === priority)
            && (!department ||
                ticket.department === department);
    });

    const tbody = $("ticket-rows");

    tbody.replaceChildren();

    if (!filtered.length) {
        const row = document.createElement("tr");
        const cell = createCell(row, "No matching incidents.");

        cell.colSpan = 6;
        tbody.appendChild(row);
        return;
    }

    for (const ticket of filtered) {
        const row = document.createElement("tr");

        createCell(
            row,
            `INC-${String(ticket.id).padStart(3, "0")}`
        );

        createCell(row, ticket.title);
        createCell(row, ticket.department);
        createPill(row, ticket.priority);
        createPill(row, ticket.status);

        const action = createCell(row, "");
        const button = document.createElement("button");

        button.textContent =
            ticket.status === "RESOLVED"
                ? "Completed" : "Resolve";

        button.disabled =
            ticket.status === "RESOLVED";

        button.addEventListener("click", async () => {
            button.disabled = true;

            try {
                await request(
                    `/api/tickets/${ticket.id}/resolve`,
                    { method: "PATCH" }
                );

                $("message").textContent =
                    "Incident successfully resolved.";

                await refresh();

            } catch (error) {
                $("message").textContent = error.message;
                button.disabled = false;
            }
        });

        action.appendChild(button);
        tbody.appendChild(row);
    }
}

function renderAnalytics(stats) {
    for (const key of [
        "total", "open", "resolved", "high_priority"
    ]) {
        $(key).textContent = stats[key];
    }

    const rate = stats.total
        ? Math.round(stats.resolved / stats.total * 100)
        : 0;

    $("rate").textContent = `${rate}%`;

    $("donut-progress").setAttribute(
        "stroke-dasharray",
        `${rate} ${100 - rate}`
    );

    const openTickets = tickets.filter(
        ticket => ticket.status === "OPEN"
    );

    for (const priority of ["HIGH", "MEDIUM", "LOW"]) {
        const count = openTickets.filter(
            ticket => ticket.priority === priority
        ).length;

        const key = priority.toLowerCase();

        $(`${key}-count`).textContent = count;

        $(`${key}-bar`).value = openTickets.length
            ? count / openTickets.length * 100
            : 0;
    }
}

async function refresh() {
    try {
        const [health, stats, result] = await Promise.all([
            request("/api/health"),
            request("/api/dashboard"),
            request("/api/tickets")
        ]);

        tickets = result;

        const healthy = health.status === "healthy";

        $("health").textContent =
            healthy ? "● API Operational" : "API Unavailable";

        $("health").classList.toggle("offline", !healthy);

        renderAnalytics(stats);
        renderTickets();

    } catch (error) {
        $("health").textContent = "API not connected";
        $("health").classList.add("offline");

        $("message").textContent =
            "Connect the FastAPI backend to load live data.";
    }
}

for (const id of [
    "search",
    "status-filter",
    "priority-filter",
    "department-filter"
]) {
    $(id).addEventListener("input", renderTickets);
}

form.addEventListener("submit", async event => {
    event.preventDefault();

    const button = form.querySelector(
        'button[type="submit"]'
    );

    button.disabled = true;

    try {
        const payload = Object.fromEntries(
            new FormData(form)
        );

        await request("/api/tickets", {
            method: "POST",
            headers: {
                "Content-Type": "application/json"
            },
            body: JSON.stringify(payload)
        });

        form.reset();
        dialog.close();

        $("message").textContent =
            "New incident created successfully.";

        await refresh();

    } catch (error) {
        $("form-message").textContent = error.message;

    } finally {
        button.disabled = false;
    }
});

refresh();
