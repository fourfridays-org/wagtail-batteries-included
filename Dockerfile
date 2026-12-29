FROM python:3.15.3-slim-bookworm

# Use a pinned uv release for reproducible dependency installation.
COPY --from=ghcr.io/astral-sh/uv:0.14.0 /uv /uvx /bin/

# Force Python stdout and stderr streams to be unbuffered.
ENV PYTHONUNBUFFERED=1

# Install system packages required by Wagtail and Django.
RUN apt-get update --yes --quiet && apt-get install --yes --quiet \
    --no-install-recommends \
    ca-certificates \
    build-essential \
    libmagic1 \
    libpq-dev \
    libjpeg62-turbo-dev \
    zlib1g-dev \
    libwebp-dev \
    git \
    && rm -rf /var/lib/apt/lists/*

# Set the working directory
WORKDIR /app

# Install into the container's system Python. Keep this layer ahead of the
# source copy so dependency installs stay cached.
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PROJECT_ENVIRONMENT=/usr/local
COPY pyproject.toml uv.lock /app/
RUN uv sync --locked --no-dev

COPY . /app
RUN python manage.py collectstatic --noinput --clear

# Port used by this container to serve HTTP.
EXPOSE 8000

# GUNICORN
CMD ["gunicorn", "--bind", ":8000", "--workers", "1", "--threads", "2","--worker-class", "gevent", "--max-requests-jitter", " 2000", "--max-requests", "1500", "wsgi"]
