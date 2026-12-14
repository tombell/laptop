"""Validate the Linux package lists before the setup reader sorts and deduplicates."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCH_NAME = re.compile(r"[a-z0-9@_+][a-z0-9@_+.-]*")
DEBIAN_NAME = re.compile(r"[a-z0-9][a-z0-9+.-]+")


def inventory_errors(root):
    errors = []

    def read(path, source, pattern, seen):
        try:
            lines = (root / path).read_text(encoding="utf-8").splitlines()
        except (OSError, UnicodeError) as error:
            errors.append(f"{path}: cannot read package list ({error})")
            return

        for number, line in enumerate(lines, 1):
            name = line.partition("#")[0].strip()
            if not name:
                continue
            location = f"{path}:{number}"
            if not pattern.fullmatch(name):
                errors.append(f"{location}: invalid {source} package name {name!r}")
            elif name in seen:
                previous, first = seen[name]
                problem = "duplicate" if previous == source else "conflicting sources for"
                errors.append(f"{location}: {problem} {name} (first listed at {first})")
            else:
                seen[name] = (source, location)

    def read_arch_group(group, seen):
        for source in ("pacman", "aur"):
            read(f"linux/arch/packages/{group}/{source}.txt", source, ARCH_NAME, seen)

    shared = {}
    read_arch_group("common", shared)
    read_arch_group("desktop", shared)
    for machine in ("thinkpad", "macbook"):
        read_arch_group(machine, shared.copy())

    read("linux/debian/packages/apt.txt", "apt", DEBIAN_NAME, {})
    return errors


if __name__ == "__main__":
    problems = inventory_errors(ROOT)
    for problem in problems:
        print(problem, file=sys.stderr)
    sys.exit(1 if problems else 0)
