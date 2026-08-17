FROM python:3.12-alpine

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .

EXPOSE 8093
# waitress (WSGI de producao) num processo/threads — o servico e' minusculo
CMD ["waitress-serve", "--host=0.0.0.0", "--port=8093", "app:app"]
