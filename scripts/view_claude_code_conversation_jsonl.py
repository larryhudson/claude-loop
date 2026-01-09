#!/usr/bin/env python3
"""Render a Claude Code JSONL conversation file as Markdown."""

from __future__ import annotations

import argparse
import json
import signal
import sys
from pathlib import Path
from typing import Any, Iterable, TextIO


def iter_jsonl(path: Path) -> Iterable[tuple[int, dict[str, Any]]]:
    with path.open("r", encoding="utf-8") as handle:
        for line_no, raw in enumerate(handle, 1):
            line = raw.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
            except json.JSONDecodeError:
                obj = {"type": "parse_error", "raw": line}
            yield line_no, obj


def extract_message_text(message: dict[str, Any]) -> str:
    content = message.get("content")
    if isinstance(content, str):
        return content.strip()
    if isinstance(content, list):
        parts: list[str] = []
        for item in content:
            if not isinstance(item, dict):
                parts.append(str(item))
                continue
            item_type = item.get("type")
            if item_type == "text":
                parts.append(item.get("text", "").strip())
            elif item_type == "tool_use":
                name = item.get("name", "tool")
                tool_input = item.get("input")
                details = ""
                if tool_input is not None:
                    details = f" {json.dumps(tool_input, ensure_ascii=True)}"
                parts.append(f"[tool_use] {name}{details}")
            elif item_type == "tool_result":
                result = item.get("content")
                if isinstance(result, str):
                    parts.append(f"[tool_result] {result.strip()}")
                else:
                    parts.append("[tool_result]")
            else:
                parts.append(json.dumps(item, ensure_ascii=True))
        return "\n\n".join(p for p in parts if p)
    return ""


def write_markdown(
    out: TextIO,
    path: Path,
    include_summaries: bool,
    include_snapshots: bool,
) -> None:
    out.write(f"# {path.name}\n\n")

    msg_index = 0
    for line_no, obj in iter_jsonl(path):
        entry_type = obj.get("type")

        if entry_type == "summary" and include_summaries:
            summary = obj.get("summary", "").strip()
            if summary:
                out.write(f"> Summary: {summary}\n\n")
            continue

        if entry_type == "file-history-snapshot" and not include_snapshots:
            continue

        if entry_type == "parse_error":
            out.write(f"## Parse Error (line {line_no})\n\n")
            out.write(obj.get("raw", "") + "\n\n")
            continue

        if entry_type not in {"user", "assistant"}:
            continue

        message = obj.get("message", {})
        role = message.get("role") or entry_type
        timestamp = obj.get("timestamp")

        msg_index += 1
        header = f"## {msg_index}. {role.title()}"
        if timestamp:
            header += f" ({timestamp})"
        out.write(header + "\n\n")

        body = extract_message_text(message)
        if not body:
            body = "[no content]"
        out.write(body + "\n\n")


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Render Claude Code JSONL conversations as Markdown."
    )
    parser.add_argument("jsonl_path", help="Path to the JSONL file to render.")
    parser.add_argument(
        "-o",
        "--output",
        help="Write Markdown to this path (default: stdout).",
    )
    parser.add_argument(
        "--include-snapshots",
        action="store_true",
        help="Include file-history snapshot entries.",
    )
    parser.add_argument(
        "--no-summaries",
        action="store_true",
        help="Skip summary entries.",
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    args = parse_args(argv)
    path = Path(args.jsonl_path)
    if not path.exists():
        print(f"error: file not found: {path}", file=sys.stderr)
        return 2

    include_summaries = not args.no_summaries
    include_snapshots = args.include_snapshots

    try:
        if args.output:
            out_path = Path(args.output)
            with out_path.open("w", encoding="utf-8") as out:
                write_markdown(out, path, include_summaries, include_snapshots)
        else:
            write_markdown(sys.stdout, path, include_summaries, include_snapshots)
    except BrokenPipeError:
        try:
            sys.stdout.close()
        except Exception:
            pass
        return 0

    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
