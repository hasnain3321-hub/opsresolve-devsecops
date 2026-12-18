ARG PYTHON_BASE=python@sha256:648478d95d4e8bc6962522ad90027fbef3ffce2cfe17f964138dfab8f2c5b6c7

FROM ${PYTHON_BASE} AS builder

ENV PIP_NO_CACHE_DIR=1

WORKDIR /build

COPY requirements.lock .

RUN python -m venv /opt/venv \
    && /opt/venv/bin/pip install \
       --no-cache-dir -r requirements.lock \
    && /opt/venv/bin/pip check \
    && /opt/venv/bin/pip uninstall \
       -y pip setuptools wheel

FROM ${PYTHON_BASE} AS runtime

ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    OPSRESOLVE_DB=/app/data/opsresolve.db

RUN apk upgrade --no-cache \
    && python -m pip uninstall \
       -y setuptools wheel pip \
    && addgroup -g 10039 opsresolve \
    && adduser -D -H -u 10039 \
       -G opsresolve opsresolve \
    && mkdir -p /app/data \
    && chown 10039:10039 /app/data

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv

COPY --chown=10039:10039 app/ /app/app/

COPY --chown=10039:10039 \
    scripts/seed-demo.py /app/scripts/seed-demo.py

USER 10039:10039

EXPOSE 8000

HEALTHCHECK --interval=10s \
    --timeout=3s \
    --start-period=15s \
    --retries=5 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/api/health', timeout=2)"

CMD ["python", "-m", "uvicorn", \
     "app.main:app", "--host", "0.0.0.0", \
     "--port", "8000", "--no-server-header"]
