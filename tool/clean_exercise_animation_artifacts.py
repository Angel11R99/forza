"""Find tiny, isolated edge marks in the imported exercise SVG frames.

Dry-run by default. Pass --apply to remove only small edge components that do
not recur in another frame for the same exercise.
"""

from __future__ import annotations

import re
import sys
from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "exercise_animations"
TOKEN = re.compile(
    r"[MmLlCcZz]|[-+]?(?:\d*\.\d+|\d+\.?\d*)(?:[eE][-+]?\d+)?"
)
VIEW_BOX = re.compile(r'viewBox="0 0 ([\d.]+) ([\d.]+)"')
TRANSFORM = re.compile(
    r'<g transform="translate\(([-\d.]+),([-\d.]+)\).*?'
    r'translate\(0\.000000,([\d.]+)\) scale\(([\d.]+),([-\d.]+)\)"'
)
PATH = re.compile(r'(<path\b[^>]*\bd=")([^"]*)(")')


@dataclass(frozen=True)
class Component:
    start: int
    end: int
    bounds: tuple[float, float, float, float]

    @property
    def center(self) -> tuple[float, float]:
        x1, y1, x2, y2 = self.bounds
        return (x1 + x2) / 2, (y1 + y2) / 2


def parse_components(path_data: str) -> list[Component]:
    tokens = list(TOKEN.finditer(path_data))
    result: list[Component] = []
    points: list[tuple[float, float]] = []
    current = (0.0, 0.0)
    start_point: tuple[float, float] | None = None
    command: str | None = None
    component_start: int | None = None
    index = 0

    def finish(end: int) -> None:
        nonlocal points, component_start
        if points and component_start is not None:
            xs = [point[0] for point in points]
            ys = [point[1] for point in points]
            result.append(
                Component(
                    component_start,
                    end,
                    (min(xs), min(ys), max(xs), max(ys)),
                )
            )
        points = []
        component_start = None

    def number() -> float:
        nonlocal index
        value = float(tokens[index].group())
        index += 1
        return value

    while index < len(tokens):
        if tokens[index].group().isalpha():
            command = tokens[index].group()
            command_start = tokens[index].start()
            index += 1
        else:
            command_start = tokens[index].start()

        if command in ("M", "m"):
            finish(command_start)
            component_start = command_start
            x, y = number(), number()
            if command == "m":
                x += current[0]
                y += current[1]
            current = (x, y)
            start_point = current
            points = [current]
            command = "l" if command == "m" else "L"
        elif command in ("L", "l"):
            while index < len(tokens) and not tokens[index].group().isalpha():
                x, y = number(), number()
                if command == "l":
                    x += current[0]
                    y += current[1]
                current = (x, y)
                points.append(current)
        elif command in ("C", "c"):
            while index < len(tokens) and not tokens[index].group().isalpha():
                values = [number() for _ in range(6)]
                curve = []
                for offset in range(0, 6, 2):
                    x, y = values[offset], values[offset + 1]
                    if command == "c":
                        x += current[0]
                        y += current[1]
                    curve.append((x, y))
                points.extend(curve)
                current = curve[-1]
        elif command in ("Z", "z"):
            if start_point is not None:
                current = start_point
                points.append(current)
            command = None
        else:
            raise ValueError(f"Unsupported SVG path command {command!r}")

    finish(len(path_data))
    return result


def frame_components(file: Path) -> list[Component]:
    content = file.read_text(encoding="utf-8")
    view_box = VIEW_BOX.search(content)
    transform = TRANSFORM.search(content)
    if view_box is None or transform is None:
        raise ValueError(f"Unrecognized SVG frame structure: {file.name}")

    width, height = map(float, view_box.groups())
    tx, ty, baseline, scale_x, scale_y = map(float, transform.groups())
    paths = list(PATH.finditer(content))
    components: list[Component] = []
    for match in paths:
        for component in parse_components(match.group(2)):
            x1, y1, x2, y2 = component.bounds
            left, right = sorted((tx + x1 * scale_x, tx + x2 * scale_x))
            top, bottom = sorted(
                (ty + baseline + y1 * scale_y, ty + baseline + y2 * scale_y)
            )
            components.append(
                Component(
                    match.start(2) + component.start,
                    match.start(2) + component.end,
                    (left, top, right, bottom),
                )
            )

    return components


def is_edge_artifact(component: Component, width: float, height: float) -> bool:
    x1, y1, x2, y2 = component.bounds
    component_width, component_height = x2 - x1, y2 - y1
    edge_distance = min(x1, y1, width - x2, height - y2)
    return (
        component_width <= 22
        and component_height <= 22
        and component_width * component_height <= 35
        and -1 <= edge_distance <= 6
    )


def should_remove(
    file: Path,
    component: Component,
    components_by_frame: dict[str, list[Component]],
    width: float,
    height: float,
) -> bool:
    if not is_edge_artifact(component, width, height):
        return False

    exercise_id = file.name.split("_", maxsplit=1)[0]
    x, y = component.center
    for name, other_components in components_by_frame.items():
        if name == file.name or not name.startswith(f"{exercise_id}_frame-"):
            continue
        for other in other_components:
            if not is_edge_artifact(other, width, height):
                continue
            other_x, other_y = other.center
            if ((x - other_x) ** 2 + (y - other_y) ** 2) ** 0.5 <= 14:
                return False
    return True


def clean(file: Path, components: list[Component]) -> None:
    content = file.read_text(encoding="utf-8")
    matches = list(PATH.finditer(content))
    removals_by_path: dict[int, list[Component]] = {}
    for component in components:
        for index, match in enumerate(matches):
            if match.start(2) <= component.start <= component.end <= match.end(2):
                removals_by_path.setdefault(index, []).append(
                    Component(
                        component.start - match.start(2),
                        component.end - match.start(2),
                        component.bounds,
                    )
                )
                break

    for index in sorted(removals_by_path, reverse=True):
        match = matches[index]
        path_data = match.group(2)
        for component in sorted(
            removals_by_path[index], key=lambda item: item.start, reverse=True
        ):
            path_data = path_data[: component.start] + path_data[component.end :]
        content = (
            content[: match.start(2)] + path_data + content[match.end(2) :]
        )
    file.write_text(content, encoding="utf-8")


def main() -> None:
    apply_changes = "--apply" in sys.argv[1:]
    frames = sorted(ASSETS.glob("*_frame-*.svg"))
    components_by_frame = {
        file.name: frame_components(file) for file in frames
    }
    changes: dict[Path, list[Component]] = {}
    for file in frames:
        content = file.read_text(encoding="utf-8")
        view_box = VIEW_BOX.search(content)
        if view_box is None:
            continue
        width, height = map(float, view_box.groups())
        flagged = [
            component
            for component in components_by_frame[file.name]
            if should_remove(
                file,
                component,
                components_by_frame,
                width,
                height,
            )
        ]
        if flagged:
            changes[file] = flagged

    action = "Cleaning" if apply_changes else "Would clean"
    for file, components in changes.items():
        print(f"{action}: {file.relative_to(ROOT)} ({len(components)} marks)")
        if apply_changes:
            clean(file, components)
    print(
        f"{len(changes)} frames, "
        f"{sum(map(len, changes.values()))} isolated edge marks"
    )
    if not apply_changes:
        print("Pass --apply to write the reviewed asset cleanup.")


if __name__ == "__main__":
    main()
