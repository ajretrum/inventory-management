# Inventory app container image (used by Railway).
#
# Two stages:
#   1. "client": build the Vue frontend into client/dist
#   2. the image that runs: the FastAPI backend, which also serves client/dist,
#      so the whole app lives at one web address

# ---------- 1. Build the frontend ----------
FROM node:22-slim AS client
WORKDIR /app/client
COPY client/package.json client/.npmrc ./
RUN npm install
COPY client ./
# The API is on the same address as the page, so call it with a relative path.
ENV VITE_API_BASE_URL=/api
RUN npm run build

# ---------- 2. Run ----------
FROM python:3.12-slim
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
COPY server/requirements.txt server/
RUN pip install --no-cache-dir -r server/requirements.txt
COPY server ./server
COPY --from=client /app/client/dist ./client/dist

# Don't run as the all-powerful root user.
RUN useradd --create-home appuser
USER appuser

WORKDIR /app/server
# Railway tells the app which port to use through the PORT variable.
EXPOSE 8001
CMD ["python", "main.py"]
