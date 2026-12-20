FROM python:3.10-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
    && useradd --create-home --shell /bin/bash appuser \
    && printf '#!/bin/sh\nexec uvicorn app.main:app --host 0.0.0.0 --port 8080\n' > /usr/local/bin/serve \
    && chmod +x /usr/local/bin/serve
COPY app ./app
USER appuser
EXPOSE 8080
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
