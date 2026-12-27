# Genomic Detection of Antimicrobial Resistance in *Escherichia coli*

**Author:** Muhammad Taha Sultan — BS Bioinformatics, Quaid-i-Azam University, Islamabad  
[Website](https://muhammadtahasultan020.github.io) · [GitHub profile](https://github.com/MuhammadTahaSultan020)


[![CI](https://github.com/MuhammadTahaSultan020/ecoli-amr-detection/actions/workflows/ci.yml/badge.svg)](https://github.com/MuhammadTahaSultan020/ecoli-amr-detection/actions/workflows/ci.yml)

An assembly-based AMR screening pipeline (SPAdes + NCBI AMRFinderPlus), validated against a known-clean negative control and a published, phenotypically-confirmed multidrug-resistant clinical isolate.

## Overview

This project screens *E. coli* genomes for acquired and intrinsic antimicrobial resistance genes using the standard clinical/public-health microbiology approach: de novo genome assembly followed by curated-database annotation. It extends an earlier variant-calling project in this portfolio, reusing its raw sequencing data and environment-management conventions.

The pipeline was deliberately validated at both ends of the expected spectrum before being trusted on new data:

- **Negative control:** a laboratory reference strain (*E. coli* K-12, SRR2584863) — correctly returned zero acquired (core-scope) resistance genes; plus-scope intrinsic features (acrF, mdtM, blaEC) and virulence/stress hits are listed in `amr_results.tsv`.
- **Positive control:** a real, published multidrug-resistant clinical bloodstream isolate — achieved 100% concordance for the seven resistance genes reported in the source paper, matching its independently confirmed genotypic and phenotypic resistance profile.

## Methodology

```text
Raw reads --> FastQC --> fastp (trim) --> SPAdes --isolate (assembly) --> AMRFinderPlus (-O Escherichia --plus)
```

Assembly-based detection was chosen over read-based screening (e.g. ARIBA/SRST2) because it mirrors real clinical/public-health workflows and required learning genome assembly, a skill not covered by prior work in this portfolio.

## Stage 1: Negative Control (E. coli K-12, SRR2584863)

Reused trimmed reads from this portfolio's variant-calling project.

| Metric | Result |
|---|---|
| Contigs | 206 |
| Total assembled length | 4,575,549 bp (98.6% of reference genome size) |
| Acquired resistance genes found | 0 |

Only intrinsic chromosomal features were detected (efflux pumps, chromosomal beta-lactamase, catalogued point-mutation positions) — the correct, expected result for a non-clinical lab strain, and a validated negative control.

## Stage 2: A Real Problem — Contamination in a Wastewater Sample

An initial attempt at a positive control used a wastewater-derived MDR isolate (SRR37188372). This surfaced two real, honestly-documented problems:

1. **Memory constraint:** SPAdes crashed with an out-of-memory error on an 8 GB RAM development machine at ~187x genome coverage. Fixed by subsampling reads to 50% (seqtk, matched random seed for correct pairing), reducing coverage to ~94x.
2. **Contamination:** even after fixing the memory issue, the resulting assembly totaled ~20 Mb versus the ~4.6-5.5 Mb expected for a single *E. coli* genome, with the excess concentrated in real, substantial contigs rather than short noise. This strongly indicated genuine multi-organism contamination in the wastewater sample — a known, plausible risk for environmental sequencing. Rather than reporting a misleading result, this sample was set aside in favor of a clinically-sourced dataset.

## Stage 3: Validated Positive Case (Clinical Isolate, Strain 266631E)

Switched to a published clinical bloodstream isolate from a sepsis patient (bioRxiv 10.1101/2025.03.21.644136) — a near-sterile specimen type, avoiding the contamination risk seen in Stage 2. The genome was already a finished hybrid Illumina+Nanopore assembly (chromosome + 9 plasmid/other contigs), so no local assembly was needed at all.

### Result: 100% concordance with the published resistance profile

| Gene | Reported in paper | Detected here | Location |
|---|---|---|---|
| blaCTX-M-15 | Yes | Yes (100% identity) | Chromosome (x2) + plasmid |
| blaTEM-1 | Yes | Yes (100% identity) | Plasmid |
| aadA5 | Yes | Yes (100% identity) | Plasmid |
| dfrA17 | Yes | Yes (100% identity) | Plasmid |
| mph(A) | Yes | Yes (100% identity) | Plasmid |
| qacEdelta1 (reported as qacE) | Yes | Yes (100% identity) | Plasmid |
| sul1 | Yes | Yes (100% identity) | Plasmid |

The plasmid-borne acquired genes co-localize on a single plasmid contig (CP183491.1), consistent with the paper's IncF-type resistance plasmid; blaCTX-M-15 is additionally present in two chromosomal copies, and blaEC was detected on CP183490.1. Additional quinolone-resistance point mutations (gyrA, parC, parE), aac(3)-IIe and mrx(A) (the mph(A) efflux partner) were also detected, consistent with the paper's confirmed phenotypic resistance to ciprofloxacin and gentamicin.

## Data Sources

- **Negative control:** SRA run SRR2584863 (*E. coli* K-12 MG1655)
- **Attempted positive control (contaminated, not used in final results):** SRA run SRR37188372, BioProject PRJNA1421069
- **Validated positive control:** *E. coli* strain 266631E, chromosome CP183489 + plasmids CP183490-CP183498 (bioRxiv 10.1101/2025.03.21.644136)

## Requirements

- SPAdes 4.3.0
- NCBI AMRFinderPlus 4.2.7, database version **2026-08-07.1** (pinned exactly; `scripts/run_amr_pipeline.sh` checks `amrfinder --database_version` and warns on any mismatch)
- FastQC 0.12.1 and fastp 0.24.0 (pinned in `environment.yml` for reruns; they were used for QC/trimming originally but were missing from the exported environment, so their original versions were not recorded)
- seqtk 1.5
- SRA-Toolkit 3.4.1
- Full environment: see `environment.yml`

```bash
conda env create -f environment.yml
conda activate amr-analysis
```

## Usage

Full pipeline (FastQC → fastp → SPAdes → assembly stats → AMRFinderPlus),
with tool and database versions recorded to `<outdir>/versions.txt`:

```bash
scripts/run_amr_pipeline.sh -1 reads_1.fastq.gz -2 reads_2.fastq.gz -o rerun_k12 -t 4
cat rerun_k12/assembly_stats.tsv
cat rerun_k12/amr_results.tsv
```

Assembly-only mode (e.g. the finished 266631E genome, no local assembly):

```bash
scripts/run_amr_pipeline.sh --assembly genome.fasta -o rerun_266631E
```

Assembly statistics for any FASTA (contigs, total length, N50, L50, GC%):

```bash
python3 scripts/assembly_stats.py assembly/contigs.fasta
```

## Results Files

- `amr_results.tsv` — AMRFinderPlus output for the K-12 negative control (11 rows: 0 acquired core-scope AMR genes, 3 core point mutations, 8 plus-scope intrinsic/virulence/stress features)
- `amr_results_266631E.tsv` — AMRFinderPlus output for the validated clinical isolate (37 rows)
- `results/assembly_evidence.md` — what the committed files do and do not evidence about the 206-contig / 4,575,549 bp K-12 assembly (the assembly FASTA is not tracked; the 10 hit contigs in `amr_results.tsv` total 933,220 bp), and how to regenerate the exact statistics
- `results/assembly_stats_reported.tsv` — reported assembly statistics with provenance per value
- `scripts/run_amr_pipeline.sh` — full QC → assembly → AMRFinderPlus run script
- `scripts/assembly_stats.py` — dependency-free assembly statistics (tested in `tests/`)

## Known Limitations

- AMRFinderPlus reports genotype based on database matching; it does not perform phenotypic susceptibility testing itself. Phenotypic validation here relies on the source publication's independently confirmed lab results, not this pipeline.
- The wastewater sample's contamination was diagnosed via assembly size/contig-count heuristics, not confirmed with a dedicated taxonomic classifier (e.g. Kraken2), which was not run due to memory constraints.
- Developed and tested on an 8 GB RAM machine; de novo assembly of high-coverage datasets (>~100x) requires subsampling on hardware this constrained.

## Relationship to Other Projects in This Portfolio

This project reuses raw sequencing data and environment-management conventions from [-Ecoli-variant-calling](https://github.com/MuhammadTahaSultan020/-Ecoli-variant-calling), extending that DNA-sequencing infrastructure into a new analysis type (AMR gene detection) rather than variant calling.

---

Part of the bioinformatics portfolio of **Muhammad Taha Sultan** (BS Bioinformatics, Quaid-i-Azam University, Islamabad). More projects: [https://muhammadtahasultan020.github.io](https://muhammadtahasultan020.github.io) · [github.com/MuhammadTahaSultan020](https://github.com/MuhammadTahaSultan020)
