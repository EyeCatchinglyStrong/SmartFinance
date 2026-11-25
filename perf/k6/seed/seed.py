"""Deterministic synthetic performance dataset generator (INV-2: zero real PII)."""

from __future__ import annotations

import argparse
import json
import os
import uuid
from pathlib import Path


def generate_seed_manifest(
    num_devices: int = 1000,
    num_users: int = 200,
    rows_per_user: int = 2000,
    num_spaces: int = 50,
    expenses_per_space: int = 2000,
) -> dict:
    devices = [
        {
            "device_id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"perf-device-{i:04d}")),
            "label": f"perf-device-{i:04d}",
        }
        for i in range(1, num_devices + 1)
    ]
    users = [
        {
            "user_id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"perf-user-{i:04d}")),
            "replica_rows": rows_per_user,
        }
        for i in range(1, num_users + 1)
    ]
    spaces = [
        {
            "space_id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"perf-space-{i:04d}")),
            "expenses": expenses_per_space,
        }
        for i in range(1, num_spaces + 1)
    ]
    return {
        "synthetic_only": True,
        "devices_count": len(devices),
        "users_count": len(users),
        "spaces_count": len(spaces),
        "devices_sample": devices[:5],
        "users_sample": users[:5],
        "spaces_sample": spaces[:5],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate deterministic synthetic k6 seed manifest")
    parser.add_argument("--out", default="perf/k6/seed/manifest.json")
    args = parser.parse_args()
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    manifest = generate_seed_manifest()
    out_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Wrote synthetic perf seed manifest to {out_path} ({os.path.getsize(out_path)} bytes)")


if __name__ == "__main__":
    main()
