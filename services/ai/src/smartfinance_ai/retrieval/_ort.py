"""ONNX Runtime with its telemetry off.

Recent onnxruntime builds start a usage-telemetry client (Microsoft OneCollector)
when the module is imported. This service must not send anything about its
inputs or hosts to third parties, so the opt-out has to be in place before the
import. The image sets ``ORT_DISABLE_TELEMETRY=1`` as well.
"""

import os

os.environ.setdefault("ORT_DISABLE_TELEMETRY", "1")

import onnxruntime

onnxruntime.disable_telemetry_events()

__all__ = ["onnxruntime"]
