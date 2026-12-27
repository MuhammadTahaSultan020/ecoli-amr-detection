#!/usr/bin/env bash
# Full AMR screening pipeline: FastQC -> fastp -> SPAdes -> assembly
# stats -> AMRFinderPlus. This is the run script behind the README
# results (K-12 negative control, SRR2584863).
#
# Usage:
#   scripts/run_amr_pipeline.sh -1 reads_1.fastq.gz -2 reads_2.fastq.gz \
#       -o results_run [--threads 4] [--skip-qc]
#   scripts/run_amr_pipeline.sh --assembly contigs.fasta -o results_run
#       (assembly-only mode, e.g. the finished 266631E genome)
#
# Pinned tools (environment.yml): FastQC 0.12.1, fastp 0.24.0,
# SPAdes 4.3.0, AMRFinderPlus 4.2.7, AMRFinderPlus database 2026-08-07.1.
# The script records every tool version and the database version into
# <outdir>/versions.txt and warns if the database version differs from
# the pinned one (set EXPECTED_AMRFINDER_DB to override, or empty to skip).
set -euo pipefail

R1="" R2="" ASSEMBLY="" OUTDIR="" THREADS=4 SKIP_QC=0
EXPECTED_AMRFINDER_DB="${EXPECTED_AMRFINDER_DB:-2026-08-07.1}"
while [ $# -gt 0 ]; do
  case "$1" in
    -1) R1="$2"; shift 2 ;;
    -2) R2="$2"; shift 2 ;;
    --assembly) ASSEMBLY="$2"; shift 2 ;;
    -o|--outdir) OUTDIR="$2"; shift 2 ;;
    -t|--threads) THREADS="$2"; shift 2 ;;
    --skip-qc) SKIP_QC=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done
[ -n "$OUTDIR" ] || { echo "ERROR: -o <outdir> is required" >&2; exit 1; }
if [ -z "$ASSEMBLY" ] && { [ -z "$R1" ] || [ -z "$R2" ]; }; then
  echo "ERROR: give either -1/-2 paired reads or --assembly <fasta>" >&2; exit 1
fi
for f in "$R1" "$R2" "$ASSEMBLY"; do
  [ -z "$f" ] || [ -f "$f" ] || { echo "ERROR: input not found: $f" >&2; exit 1; }
done
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$OUTDIR"
VERSIONS="$OUTDIR/versions.txt"
: > "$VERSIONS"
record() { echo "$1: $2" | tee -a "$VERSIONS"; }

# --- AMRFinderPlus database version check (before any long step) ---
command -v amrfinder >/dev/null || { echo "ERROR: amrfinder not on PATH (activate the conda env)" >&2; exit 1; }
DB_INFO="$(amrfinder --database_version 2>&1 || true)"
echo "$DB_INFO" >> "$VERSIONS"
DB_VERSION="$(echo "$DB_INFO" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}\.[0-9]+' | tail -1 || true)"
record "amrfinderplus_database_detected" "${DB_VERSION:-unknown}"
if [ -n "$EXPECTED_AMRFINDER_DB" ] && [ "$DB_VERSION" != "$EXPECTED_AMRFINDER_DB" ]; then
  echo "WARNING: AMRFinderPlus database is '${DB_VERSION:-unknown}', pinned version is" >&2
  echo "  $EXPECTED_AMRFINDER_DB. Results may differ from the README tables." >&2
  echo "  Install the pinned database or set EXPECTED_AMRFINDER_DB to accept this one." >&2
fi

CONTIGS="$ASSEMBLY"
if [ -z "$ASSEMBLY" ]; then
  for tool in fastqc fastp spades.py; do
    command -v "$tool" >/dev/null || { echo "ERROR: $tool not on PATH (activate the conda env)" >&2; exit 1; }
  done
  record "fastqc" "$(fastqc --version 2>&1 | head -1)"
  record "fastp" "$(fastp --version 2>&1 | head -1)"
  record "spades" "$(spades.py --version 2>&1 | head -1)"

  if [ "$SKIP_QC" -eq 0 ]; then
    echo "== FastQC (raw reads) =="
    mkdir -p "$OUTDIR/fastqc_raw"
    fastqc -t "$THREADS" -o "$OUTDIR/fastqc_raw" "$R1" "$R2"
  fi

  echo "== fastp trimming =="
  fastp -i "$R1" -I "$R2" \
        -o "$OUTDIR/trimmed_1.fastq.gz" -O "$OUTDIR/trimmed_2.fastq.gz" \
        --thread "$THREADS" \
        --html "$OUTDIR/fastp.html" --json "$OUTDIR/fastp.json"

  if [ "$SKIP_QC" -eq 0 ]; then
    echo "== FastQC (trimmed reads) =="
    mkdir -p "$OUTDIR/fastqc_trimmed"
    fastqc -t "$THREADS" -o "$OUTDIR/fastqc_trimmed" \
           "$OUTDIR/trimmed_1.fastq.gz" "$OUTDIR/trimmed_2.fastq.gz"
  fi

  echo "== SPAdes assembly (--isolate) =="
  spades.py --isolate \
            -1 "$OUTDIR/trimmed_1.fastq.gz" -2 "$OUTDIR/trimmed_2.fastq.gz" \
            -o "$OUTDIR/assembly" -t "$THREADS"
  CONTIGS="$OUTDIR/assembly/contigs.fasta"
fi

echo "== Assembly statistics =="
python3 "$SCRIPT_DIR/assembly_stats.py" "$CONTIGS" \
        --json "$OUTDIR/assembly_stats.json" | tee "$OUTDIR/assembly_stats.tsv"

echo "== AMRFinderPlus (-O Escherichia --plus) =="
amrfinder -n "$CONTIGS" -O Escherichia --plus \
          --threads "$THREADS" -o "$OUTDIR/amr_results.tsv"

echo "Done. Results in $OUTDIR (amr_results.tsv, assembly_stats.tsv, versions.txt)"
