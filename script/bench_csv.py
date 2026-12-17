#!/usr/bin/env python3
"""Build and time each benchmark variant, and append the average to a CSV."""

import argparse
import csv
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
DEFAULT_CSV = REPO / "testdata" / "bench_results.csv"
BENCH_BIN = REPO / "zig-out" / "bin" / "bench"
HANDS_PER_RUN = 1_000_000

CONFIGS = [
    ("phe_c", "high5"),
    ("phe_c", "high6"),
    ("phe_c", "high7"),
    ("eval", "high5"),
    ("eval", "high6"),
    ("eval", "high7"),
    ("eval", "high8"),
    ("eval", "short5"),
    ("eval", "short6"),
    ("eval", "short7"),
    ("eval", "short8"),
    ("eval", "low5"),
    ("eval", "low6"),
    ("eval", "low7"),
    ("eval", "low8"),
    ("eval", "lowstd5"),
    ("eval", "lowstd6"),
    ("eval", "lowstd7"),
    ("eval", "lowstd8"),
    ("phe_c", "omaha"),
    ("eval", "omaha"),
    ("eval", "omaha8"),
    ("eval-parse", "high5"),
    ("eval-parse", "high7"),
    ("eval-parse", "short5"),
    ("eval-parse", "short7"),
    ("eval-parse", "low5"),
    ("eval-parse", "low7"),
    ("eval-parse", "omaha"),
    ("eval-parse", "omaha8"),
]

FIELDS = ["timestamp", "target", "variant", "time_ms", "mhands_per_s", "commit"]

def build(target: str, variant: str, release: str, strip: str) -> None:
    cmd = [
        "zig", "build", "bench",
        f"-Dbench-variant={variant}",
        f"--release={release}",
        f"-Dstrip={strip}",
        f"-Dbench-target={target}",
    ]
    subprocess.run(cmd, cwd=REPO, check=True, stdout=subprocess.DEVNULL)


def time_run() -> float:
    """Run the benchmark binary once and return wall-clock time in milliseconds."""
    start = time.perf_counter()
    subprocess.run([str(BENCH_BIN)], cwd=REPO, check=True, stdout=subprocess.DEVNULL)
    return (time.perf_counter() - start) * 1000.0

def git_commit_short():
    return subprocess.run(
        ["git", "rev-parse", "--short", "HEAD"],
        capture_output=True, text=True, check=True,
    ).stdout.strip()

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-n", "--runs", type=int, default=8, help="timed runs per config")
    parser.add_argument("-w", "--warmup", type=int, default=1, help="untimed runs before timing")
    parser.add_argument("-o", "--output", type=Path, default=DEFAULT_CSV, help="CSV path")
    parser.add_argument("--release", default="fast", help="value for --release")
    parser.add_argument("--strip", default="true", help="value for -Dstrip")
    args = parser.parse_args()

    args.output.parent.mkdir(parents=True, exist_ok=True)
    write_header = not args.output.exists() or args.output.stat().st_size == 0

    configs = [c for c in CONFIGS]
    timestamp = datetime.now(timezone.utc).isoformat(timespec="seconds");
    commit = git_commit_short()
    with args.output.open("a", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=FIELDS)
        if write_header:
            writer.writeheader()

        for target, variant in configs:
            print(f"{target} {variant}", file=sys.stderr)
            build(target, variant, args.release, args.strip)

            for _ in range(args.warmup):
                time_run()

            times = []
            for run in range(1, args.runs + 1):
                ms = time_run()
                times.append(ms)
                # print(f"  run {run}/{args.runs}: {ms:.3f} ms", file=sys.stderr)

            avg_ms = sum(times) / len(times)
            row = {
                "timestamp": timestamp,
                "target": target,
                "variant": variant,
                "time_ms": round(avg_ms, 3),
                "mhands_per_s": round(HANDS_PER_RUN / (avg_ms / 1000.0) / 1e6, 2),
                "commit": commit,
            }
            writer.writerow(row)
            # print(f"  average: {row['time_ms']} ms", file=sys.stderr)
        writer.writerow({})
        f.flush()

    print(f"Results appended to {args.output}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
