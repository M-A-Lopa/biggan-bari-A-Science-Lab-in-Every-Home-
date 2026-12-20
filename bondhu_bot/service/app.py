"""Bondhu AI service. Start it with start_service.ps1 (or: python -m service.app [--lan]).

POST /v1/detect  text + content ids in, dataset ids out
GET  /v1/health  is the model ready?

Nothing typed by a student is stored or logged here, and no name or email is accepted.
"""
from __future__ import annotations

import sys
from contextlib import asynccontextmanager
from typing import Literal

import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel, ConfigDict, Field

from engine import Engine

engine: Engine | None = None


@asynccontextmanager
async def lifespan(_: FastAPI):
    global engine
    engine = Engine(device="cpu")  # as fast as the graphics card for one sentence, and lighter on the PC
    engine.ask("গরম শুরু")  # the first call is slow
    yield


app = FastAPI(title="Bondhu AI", lifespan=lifespan)


class DetectIn(BaseModel):
    model_config = ConfigDict(extra="forbid")

    text: str = Field(min_length=1, max_length=2000)  # a written answer can be long
    source: Literal["bot_question", "why_box", "self_assessed", "lab_question"] = "bot_question"
    chapter_id: str = Field("", max_length=40)
    activity_id: str = Field("", max_length=40)
    answer_correct: bool = False


@app.get("/v1/health")
def health() -> dict:
    return {"ok": engine is not None, "model_version": engine.version if engine else ""}


@app.post("/v1/detect")
def detect(body: DetectIn) -> dict:
    if body.source == "why_box":
        return engine.check_reason(body.text, body.activity_id, body.answer_correct)
    if body.source == "self_assessed":
        return engine.check_written(body.text, body.activity_id)
    return engine.ask(body.text, body.chapter_id)


if __name__ == "__main__":
    # --lan lets a phone on the same Wi-Fi connect; without it only this PC can.
    uvicorn.run(app, host="0.0.0.0" if "--lan" in sys.argv else "127.0.0.1", port=8000, access_log=False)
