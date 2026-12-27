# Assembly evidence (from committed files only)

The K-12 assembly FASTA itself is not tracked in git (large, regenerable
with `scripts/run_amr_pipeline.sh` from SRA run SRR2584863), so the
headline assembly numbers cannot be recomputed from this repository
alone. This file records exactly what the committed files do and do not
evidence, so the claim is checkable rather than asserted.

## Reported in README (from the original SPAdes run)

| Metric | Reported |
|---|---|
| Contigs | 206 |
| Total assembled length | 4,575,549 bp |
| Fraction of MG1655 reference (4,641,652 bp) | 98.6% (4,575,549 / 4,641,652 = 0.9858) |

## Directly evidenced by `amr_results.tsv`

AMRFinderPlus hit contigs carry SPAdes header lengths/coverage. The
11 hits in `amr_results.tsv` fall on 10 distinct contigs:

| Contig | Length (bp) | Coverage |
|---|---|---|
| NODE_4 | 211,581 | 40.647449 |
| NODE_6 | 193,337 | 38.530306 |
| NODE_18 | 97,805 | 36.509424 |
| NODE_20 | 83,160 | 35.320463 |
| NODE_22 | 80,629 | 48.703161 |
| NODE_24 | 75,009 | 32.053328 |
| NODE_25 | 73,125 | 44.925255 |
| NODE_27 | 65,616 | 34.768291 |
| NODE_32 | 47,151 | 32.666759 |
| NODE_55 | 5,807 | 34.261955 |

These 10 contigs alone total 933,220 bp, consistent with (and a
lower bound on) the reported 4,575,549 bp total; the remaining contigs
carried no AMRFinderPlus hits and so do not appear in the table. Node
ids in the table reach NODE_55, and SPAdes numbers contigs
sequentially, which is consistent with a few-hundred-contig assembly
but does not by itself prove exactly 206.

## How to regenerate the exact statistics

```bash
conda env create -f environment.yml && conda activate amr-analysis
# download SRR2584863 paired reads (SRA Toolkit), then:
scripts/run_amr_pipeline.sh -1 SRR2584863_1.fastq.gz -2 SRR2584863_2.fastq.gz -o rerun_k12
cat rerun_k12/assembly_stats.tsv   # contigs, total length, N50, L50, GC%
cat rerun_k12/versions.txt         # tool + AMRFinderPlus database versions
```

`scripts/assembly_stats.py` computes contig count, total length,
largest contig, N50, L50 and GC% from any assembly FASTA:

```bash
python3 scripts/assembly_stats.py assembly/contigs.fasta
```

## AMRFinderPlus tables, verified

- `amr_results.tsv` (K-12): 11 rows; 0 acquired core-scope AMR genes
  (the negative-control result); 3 core rows are all point mutations
  (cyaA_S352T, pmrB_E121K, rpsL_K43T); the rest are plus-scope
  intrinsic/virulence/stress features.
- `amr_results_266631E.tsv` (clinical isolate): 37 rows; all seven
  paper-reported genes detected at 100.00% identity
  (blaCTX-M-15 x3: CP183489.1 x2 + CP183491.1; blaTEM-1, aadA5, dfrA17,
  mph(A), qacEdelta1, sul1 on CP183491.1), plus aac(3)-IIe and mrx(A)
  on the same plasmid contig and gyrA/parC/parE point mutations.
