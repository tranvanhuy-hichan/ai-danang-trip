FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /srv
COPY agent_mcp/requirements.txt agent_mcp/requirements.txt
RUN pip install --no-cache-dir -r agent_mcp/requirements.txt
COPY agent_mcp agent_mcp
RUN useradd -m app && chown -R app /srv
USER app
EXPOSE 8765
CMD ["python", "-m", "agent_mcp", "--http"]
