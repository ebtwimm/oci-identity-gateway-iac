from fastapi import FastAPI
from opentelemetry import trace
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor

# Initialize OpenTelemetry Tracer Provider
provider = TracerProvider()
trace.set_tracer_provider(provider)

# This automatically reads OTEL_EXPORTER_OTLP_ENDPOINT and headers from your environment variables
processor = BatchSpanProcessor(OTLPSpanExporter())
provider.add_span_processor(processor)

app = FastAPI(title="Auth Service", version="1.0.0")

# Automatically instrument FastAPI to capture all incoming requests as traces
FastAPIInstrumentor.instrument_app(app)

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "auth-service"}

@app.get("/login")
def login():
    return {"message": "Authentication successful, token issued."}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)