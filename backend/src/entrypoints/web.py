from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(title="hand-off.me")


class Health(BaseModel):
    status: str


@app.get("/health")
def health() -> Health:
    return Health(status="ok")
