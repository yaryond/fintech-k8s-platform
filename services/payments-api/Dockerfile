# syntax=docker/dockerfile:1

# ---- build: install dependencies into an isolated virtualenv ----
FROM python:3.13-slim AS build

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

COPY requirements.txt /tmp/requirements.txt
RUN python -m venv /opt/venv \
 && /opt/venv/bin/pip install -r /tmp/requirements.txt \
 && /opt/venv/bin/pip uninstall -y pip

# ---- runtime: no build tools, no pip, non-root, read-only friendly ----
FROM python:3.13-slim

# Base images lag behind Debian security fixes: apply them at build time.
# Then remove pip as well: nothing installs packages at runtime.
RUN apt-get update \
 && apt-get upgrade -y --no-install-recommends \
 && rm -rf /var/lib/apt/lists/* \
 && python -m pip uninstall -y pip

ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

COPY --from=build /opt/venv /opt/venv
WORKDIR /app
COPY app/ ./app/

# Numeric UID/GID so Kubernetes can verify runAsNonRoot.
USER 10001:10001
EXPOSE 8080

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080", "--no-access-log"]
