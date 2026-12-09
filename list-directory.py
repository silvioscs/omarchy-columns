#!/usr/bin/env python3
"""Read one sorted page outside the desktop shell, using bounded memory."""
import argparse
import heapq
import json
import os

PAGE_SIZE = 128


def entry_key(entry):
    return (0 if entry["isDir"] else 1, entry["name"].lower(), entry["name"])


def read_page(path, needle="", cursor=None, direction="next"):
    """Scan lazily; the heap holds at most PAGE_SIZE + 1 directory entries."""
    boundary = tuple(cursor) if cursor is not None else None
    opposite = False
    needle = needle.lower()

    def candidates():
        nonlocal opposite
        with os.scandir(path) as directory:
            for item in directory:
                if item.name.startswith(".") or needle not in item.name.lower():
                    continue
                try:
                    is_dir = item.is_dir()
                    # Match the old browser: directories, regular files and their links.
                    if not is_dir and not item.is_file():
                        continue
                except OSError:
                    continue
                entry = {"name": item.name, "isDir": is_dir}
                key = entry_key(entry)
                if boundary is not None:
                    eligible = key < boundary if direction == "previous" else key > boundary
                    if not eligible:
                        opposite = True
                        continue
                yield entry

    select = heapq.nlargest if direction == "previous" else heapq.nsmallest
    page = select(PAGE_SIZE + 1, candidates(), key=entry_key)
    more = len(page) > PAGE_SIZE
    page = page[:PAGE_SIZE]
    if direction == "previous":
        page.reverse()
    return {
        "entries": page,
        "hasPrevious": more if direction == "previous" else opposite,
        "hasNext": opposite if direction == "previous" else more,
        "first": entry_key(page[0]) if page else None,
        "last": entry_key(page[-1]) if page else None,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--directory", required=True)
    parser.add_argument("--filter", default="")
    parser.add_argument("--cursor", default="null")
    parser.add_argument("--direction", choices=("next", "previous"), default="next")
    args = parser.parse_args()
    try:
        cursor = json.loads(args.cursor)
        if cursor is not None and (
            not isinstance(cursor, list) or len(cursor) != 3
            or type(cursor[0]) is not int or cursor[0] not in (0, 1)
            or not all(isinstance(value, str) for value in cursor[1:])
        ):
            raise ValueError("invalid cursor")
        result = read_page(args.directory, args.filter, cursor, args.direction)
    except (OSError, ValueError):
        result = {"error": "read-failed", "entries": []}
    # ASCII escaping also preserves filenames that resemble markup or contain #.
    print(json.dumps(result, ensure_ascii=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
