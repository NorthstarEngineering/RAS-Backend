FROM python:3.10-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
    && printf '#!/bin/sh\nexec uvicorn app.main:app --host 0.0.0.0 --port 8080\n' > /usr/local/bin/serve \
    && chmod 755 /usr/local/bin/serve
COPY app ./app
# SageMaker hosting runs custom inference containers as root. Do not switch
# to a non-root USER: SageMaker's model and runtime paths may require root access.
EXPOSE 8080
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
