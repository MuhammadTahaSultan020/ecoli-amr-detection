#!/usr/bin/env python3
"""Assembly statistics from a FASTA file (plain or gzipped).

Usage: python3 scripts/assembly_stats.py contigs.fasta[.gz] [--json out.json]
Prints a TSV summary: contig count, total length, largest contig,
N50, L50, GC %. No third-party dependencies.
"""
import argparse, gzip, json, sys
from pathlib import Path

def read_lengths_gc(path):
    opener = gzip.open if str(path).endswith(".gz") else open
    lengths, gc, bases = [], 0, 0
    current = 0
    with opener(path, "rt") as fh:
        for line in fh:
            line = line.strip()
            if line.startswith(">"):
                if current:
                    lengths.append(current)
                current = 0
            elif line:
                seq = line.upper()
                current += len(seq)
                gc += seq.count("G") + seq.count("C")
                bases += len(seq)
    if current:
        lengths.append(current)
    return lengths, gc, bases

def stats(path):
    lengths, gc, bases = read_lengths_gc(path)
    if not lengths:
        raise SystemExit(f"No sequences found in {path}")
    lengths.sort(reverse=True)
    total = sum(lengths)
    running, n50, l50 = 0, lengths[-1], len(lengths)
    for i, length in enumerate(lengths, 1):
        running += length
        if running >= total / 2:
            n50, l50 = length, i
            break
    return {
        "file": str(path),
        "contigs": len(lengths),
        "total_length_bp": total,
        "largest_contig_bp": lengths[0],
        "n50_bp": n50,
        "l50": l50,
        "gc_percent": round(100 * gc / bases, 2) if bases else 0.0,
        "contigs_ge_1000bp": sum(1 for x in lengths if x >= 1000),
    }

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("fasta")
    ap.add_argument("--json", help="also write JSON to this path")
    args = ap.parse_args()
    result = stats(Path(args.fasta))
    for key, value in result.items():
        print(f"{key}\t{value}")
    if args.json:
        Path(args.json).write_text(json.dumps(result, indent=2) + "\n")

if __name__ == "__main__":
    main()
