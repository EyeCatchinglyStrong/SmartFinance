"""Command-line entrypoint.

One image, several roles: each deployable (``ai-api``, ``ai-worker``) and each
offline job (eval runs) is a subcommand. Server and worker commands land with
their feature branches.
"""

import argparse
import asyncio
import json
import logging
import sys
from collections.abc import Sequence

from smartfinance_ai import __version__
from smartfinance_ai.config import get_settings
from smartfinance_ai.log import configure_logging

logger = logging.getLogger("smartfinance_ai")


def _cmd_version(_: argparse.Namespace) -> int:
    print(__version__)
    return 0


def _cmd_check_config(_: argparse.Namespace) -> int:
    settings = get_settings()
    configure_logging(settings)
    logger.info("configuration loaded", extra={"version": __version__})
    print(json.dumps(settings.model_dump(mode="json"), indent=2))
    return 0


def _cmd_serve(_: argparse.Namespace) -> int:
    from smartfinance_ai.server.app import serve  # heavy imports only for this role

    settings = get_settings()
    configure_logging(settings)
    asyncio.run(serve(settings))
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="smartfinance-ai")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("version", help="print the service version").set_defaults(func=_cmd_version)
    sub.add_parser("check-config", help="load and print effective configuration").set_defaults(
        func=_cmd_check_config
    )
    sub.add_parser("serve", help="run the gRPC API (ai-api)").set_defaults(func=_cmd_serve)

    return parser


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    code: int = args.func(args)
    return code


if __name__ == "__main__":
    sys.exit(main())
