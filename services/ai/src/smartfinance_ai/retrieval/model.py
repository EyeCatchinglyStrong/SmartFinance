"""Pinned embedding model files and their download.

The service never pulls "latest": a model is a repository *and* a commit, and every
file is checked against its SHA-256 before it is used. The model id recorded on
each prediction (INV-6) includes the revision, so a model upgrade is visible in
the data.

Files are not baked into the image. A pod gets them from a volume, filled once by
``smartfinance-ai download-model`` (an init container, or a CI cache step).
"""

import hashlib
import logging
from dataclasses import dataclass
from pathlib import Path

import httpx

logger = logging.getLogger(__name__)

_CHUNK = 1 << 20


@dataclass(frozen=True, slots=True)
class ModelFile:
    remote_path: str
    sha256: str
    size: int

    @property
    def name(self) -> str:
        return self.remote_path.rsplit("/", 1)[-1]


@dataclass(frozen=True, slots=True)
class ModelSpec:
    repo: str
    revision: str
    onnx: ModelFile
    tokenizer: ModelFile
    dim: int
    # E5 models are trained with an instruction prefix. "query: " is the one for
    # symmetric tasks (short text vs short text), which merchant matching is.
    prefix: str = ""
    max_tokens: int = 64

    @property
    def model_id(self) -> str:
        return f"{self.repo}@{self.revision[:7]}"

    @property
    def files(self) -> tuple[ModelFile, ...]:
        return (self.onnx, self.tokenizer)


# MIT licensed, 118M parameters, 384 dimensions, ~100 languages including Persian.
# The int8 export is 118 MB (fp32 is 470 MB) and runs on any CPU; VNNI only makes
# it faster.
MULTILINGUAL_E5_SMALL = ModelSpec(
    repo="intfloat/multilingual-e5-small",
    revision="614241f622f53c4eeff9890bdc4f31cfecc418b3",
    onnx=ModelFile(
        "onnx/model_qint8_avx512_vnni.onnx",
        "dd476dd0c2514e9b9be83aeb3853fac0763e0bdf4a71645407587d77c48a2d88",
        118_346_824,
    ),
    tokenizer=ModelFile(
        "onnx/tokenizer.json",
        "0b44a9d7b51c3c62626640cda0e2c2f70fdacdc25bbbd68038369d14ebdf4c39",
        17_082_730,
    ),
    dim=384,
    prefix="query: ",
)


class ModelFileError(RuntimeError):
    pass


def missing_files(spec: ModelSpec, directory: Path) -> list[str]:
    """Files absent or of the wrong size. Cheap; ``download_model`` checks hashes."""
    return [
        f.name
        for f in spec.files
        if not (directory / f.name).is_file() or (directory / f.name).stat().st_size != f.size
    ]


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as fh:
        while chunk := fh.read(_CHUNK):
            digest.update(chunk)
    return digest.hexdigest()


def download_model(spec: ModelSpec, directory: Path, client: httpx.Client) -> list[str]:
    """Fetch every missing or corrupt file into ``directory``. Returns names fetched.

    ``client`` carries the hub base URL (huggingface.co or a mirror). Interrupted
    downloads resume from a ``.part`` file, which matters on slow links. A file is
    moved into place only after its hash matches.
    """
    directory.mkdir(parents=True, exist_ok=True)
    fetched: list[str] = []
    for file in spec.files:
        target = directory / file.name
        if target.is_file() and _sha256(target) == file.sha256:
            continue
        part = directory / f"{file.name}.part"
        offset = part.stat().st_size if part.is_file() else 0
        if offset > file.size:
            part.unlink()
            offset = 0
        if offset < file.size:
            headers = {"Range": f"bytes={offset}-"} if offset else {}
            url = f"/{spec.repo}/resolve/{spec.revision}/{file.remote_path}"
            logger.info("downloading model file", extra={"file": file.name, "offset": offset})
            with client.stream("GET", url, headers=headers, follow_redirects=True) as response:
                response.raise_for_status()
                if offset and response.status_code != httpx.codes.PARTIAL_CONTENT:
                    offset = 0  # server ignored the range: start over
                with part.open("ab" if offset else "wb") as fh:
                    for chunk in response.iter_bytes(_CHUNK):
                        fh.write(chunk)
        actual = _sha256(part)
        if actual != file.sha256:
            part.unlink()
            raise ModelFileError(f"{file.name}: sha256 {actual} does not match the pinned hash")
        part.replace(target)
        fetched.append(file.name)
    return fetched
