"""protoc plugin that runs grpc_tools.protoc and mypy-protobuf over buf's input.

buf speaks the plugin protocol (a CodeGeneratorRequest on stdin), while
grpc_tools.protoc is a whole compiler. This hands the request's descriptors to
protoc and returns the files it writes.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from google.protobuf import descriptor_pb2
from google.protobuf.compiler import plugin_pb2


def strip_json_names(messages) -> None:
    """Drop the json_name buf adds, as protoc does when it compiles .proto files."""
    for message in messages:
        for field in [*message.field, *message.extension]:
            field.ClearField("json_name")
        strip_json_names(message.nested_type)


def main() -> int:
    request = plugin_pb2.CodeGeneratorRequest.FromString(sys.stdin.buffer.read())
    response = plugin_pb2.CodeGeneratorResponse(
        supported_features=plugin_pb2.CodeGeneratorResponse.FEATURE_PROTO3_OPTIONAL
    )
    for file in request.proto_file:
        strip_json_names(file.message_type)
    with tempfile.TemporaryDirectory() as tmp:
        descriptors = Path(tmp, "descriptors.binpb")
        descriptors.write_bytes(
            descriptor_pb2.FileDescriptorSet(file=request.proto_file).SerializeToString()
        )
        out = Path(tmp, "out")
        out.mkdir()
        result = subprocess.run(
            [
                sys.executable,
                "-m",
                "grpc_tools.protoc",
                f"--descriptor_set_in={descriptors}",
                f"--python_out={out}",
                f"--grpc_python_out={out}",
                f"--mypy_out={out}",
                f"--mypy_grpc_out={out}",
                *request.file_to_generate,
            ],
            capture_output=True,
            text=True,
        )
        if result.returncode != 0:
            response.error = result.stderr
        else:
            for path in sorted(p for p in out.rglob("*") if p.is_file()):
                response.file.add(name=path.relative_to(out).as_posix(), content=path.read_text())
    sys.stdout.buffer.write(response.SerializeToString())
    return 0


if __name__ == "__main__":
    sys.exit(main())
