"""Versioned prompt registry (ADR-0010).

Prompts are files in this package named ``<id>.v<major>.toml``. Each declares a
semantic ``version`` that is recorded on every prediction it produces (INV-6), so
any label can be traced back to the exact prompt text that made it.

Changing a prompt means a new version and a passing eval run (QA-10).
"""

import tomllib
from dataclasses import dataclass
from functools import cache
from importlib import resources


class PromptError(LookupError):
    pass


@dataclass(frozen=True, slots=True)
class Prompt:
    id: str
    version: str
    system: str
    user: str

    @property
    def ref(self) -> str:
        """``classify@1.0.0``: what goes into ``Prediction.prompt_version``."""
        return f"{self.id}@{self.version}"


@cache
def load_prompt(prompt_id: str, major: int = 1) -> Prompt:
    resource = resources.files(__package__) / f"{prompt_id}.v{major}.toml"
    try:
        raw = tomllib.loads(resource.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise PromptError(f"no prompt {prompt_id!r} v{major}") from exc
    if raw.get("id") != prompt_id:
        raise PromptError(f"file declares id {raw.get('id')!r}, expected {prompt_id!r}")
    version = str(raw["version"])
    if not version.startswith(f"{major}."):
        raise PromptError(f"{prompt_id} v{major} file declares version {version}")
    return Prompt(prompt_id, version, raw["system"].strip(), raw["user"].strip())
