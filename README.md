# Arabidopsis thaliana Altai-5 genome annotation

Course project covering transposable element (TE) annotation, structural and functional gene annotation, and comparative genomics. The [final report](report/Report_annotation_2026_sara_rais_Arabidopsis_thaliana_Altai_5.pdf) presents selected results. The figure collection also includes additional exports and variants.

| Directory | Contents |
|---|---|
| [`scripts/`](scripts/) | Numbered Slurm launchers and associated R and Perl scripts |
| [`plots/`](plots/) | Existing PDF and PNG figures, including native EDTA figures, GENESPACE dotplots and riparian plots |
| [`summaries/`](summaries/) | Compact tables and summaries for TE annotation, annotation quality, functional annotation and comparative genomics |
| [`report/`](report/) | Final report |
| Local working directories | `data/` for inputs, `logs/` for Slurm logs, `results/TE_annotation/` for repeat annotation, and `output/` for MAKER and comparative analyses |

## Workflow

| Course weeks | Script groups | Main outputs and dependencies |
|---|---|---|
| 1–2 · Repeats | **01** EDTA. **02–03** intact LTR classification and identity plots. **04** FASTA index and TE-density plot. **05–07** library classification and clade or combined density plots. **08–10** RepeatMasker parsing and divergence landscapes. | EDTA writes the TE library, genomic TE GFF3, raw intact LTRs and RepeatMasker results to `results/TE_annotation/EDTA/`. LTR identity and divergence are independent branches. Plots 06–07 use the library classification from 05 and the index from 04. Plots 09 and 10 both use the table from 08. |
| 3 · Genes and quality | **11–15** MAKER, merge, ID mapping, InterProScan and GFF enrichment. **16–18** AED distribution and plots. **19–21** quality filter, gene feature extraction and filtered FASTAs. **22** Pfam by AED. **23–25** representative isoforms, BUSCO and its plots. **26–27** AGAT and gene/TE density. | MAKER uses the EDTA library. Outputs include filtered GFF3 and protein/transcript FASTAs in `output/MAKER/final/`. The AED plots read a table derived from the renamed GFF. Filtering uses the InterProScan-enriched GFF. AGAT can run once the filtered gene GFF3 exists. The gene/TE plot also uses the EDTA GFF3, TEsorter library classification and FASTA index. |
| 4–5 · Comparisons | **28–29** BLASTp and UniProt descriptions. **30–31** prepare five BED/FASTA pairs and run GENESPACE. **32–33** pan-gene summaries, copy variation and frequency plots. **34** synteny maps. | BLASTp uses the filtered proteins. GENESPACE uses the filtered gene GFF3 and longest proteins from 23, independently of BLASTp. Groups 32 and 33 read the same TAIR10 pan-gene table from 31. Group 34 reads the GENESPACE parameters and synteny results. Outputs are under `output/comparisons/`. |

The initial divergence and AED plots are retained in groups 09 and 17 alongside the revised plots in groups 10 and 18. The pangene frequency figure in 33 is an additional view alongside the frequency and copy-number outputs from 32. Existing graphical variants and PDF/PNG exports are preserved. The publication copies in `plots/` are separate from the native output directories.

## Inputs and software

The local inputs are `data/assemblies/ERR11437324_Altai-5.fa` and `data/assemblies/results_trinity.Trinity.fasta`. The workflow starts from the assembly and the existing Trinity transcriptome. MAKER also needs four local control files (`maker_opts.ctl`, `maker_bopts.ctl`, `maker_exe.ctl`, `maker_evm.ctl`). Obtain the templates from the course resources and set the absolute assembly, transcriptome and EDTA library paths in `maker_opts.ctl`.

The scripts reference the course resource tree at `/data/courses/genome_annotation_resources/2026`. It supplies TAIR10 CDS and proteins, reviewed plant UniProt and the corrected UniProt FASTA used for descriptions, PTREP20, the InterProScan data, and BED/FASTA pairs for TAIR10 and the Lian et al. accessions Kar_1, Are_6 and Etna_2. Running on another cluster requires access to these inputs or corresponding local resources and compatible software. The repository depends on these external resources.

| Software | Version recorded in scripts, container names or existing logs |
|---|---|
| EDTA, TEsorter, MAKER, InterProScan, AGAT | EDTA 2.3.0 with TIR-Learner4, TEsorter 1.3.0, MAKER 3.01.03, InterProScan 5.70, AGAT 1.4.1 |
| R, BUSCO, BLAST+ | Course analysis image labelled R 4.4, BUSCO 5.4.2, BLAST+ 2.15.0 |
| GENESPACE and OrthoFinder | GENESPACE 1.2.3 and OrthoFinder 2.5.5, recorded in the five-genome run logs (`genespace_5genomes_21023097.err` and `genespace_5genomes_21023097.out`, respectively). The launchers use the course image `genespace_latest.sif`. |

EDTA runs the full workflow with annotation, sensitivity and full-length element retention enabled. TEsorter uses `rexdb-plant`. The divergence workflow excludes zero-divergence records and bins at 1 percentage point. The revised landscape uses a substitution rate of `8.22e-9` to estimate divergence time. MAKER uses the Arabidopsis AUGUSTUS model and allows alternative splicing. The quality workflow integrates Pfam, uses AED bins of 0.025 and retains transcripts with AED below 1 or Pfam support. BUSCO uses `brassicales_odb10` with the longest protein and transcript selected separately for each gene. BLASTp uses an E-value threshold of `1e-5`. GENESPACE uses TAIR10 as the pan-gene reference and initializes 20 cores.

## Running on a Slurm cluster

From the repository root, create the log directory and submit the launcher for the intended step after its prerequisites are available. The shell launchers invoke the paired R or Perl scripts where applicable.

```bash
mkdir -p logs
sbatch scripts/01-run_EDTA.sh
# After the EDTA library and MAKER inputs and controls are ready:
sbatch scripts/11-run_maker.sh
```

Review `WORKDIR`, `COURSEDIR` and hard-coded paths in both the launchers and the R scripts before submitting. Adapt the Slurm partition, account, reservation, CPU count, memory and time requests. Course reservations are date-specific. Match the CPU request to fixed thread counts in the scripts, and check Apptainer bind paths, environment modules and writable scratch space. The MAKER launcher expects submission from the project root, using `SLURM_SUBMIT_DIR`. Several steps require substantial disk space or refuse to overwrite existing outputs.

For the BUSCO plots, place the two BUSCO short-summary TXT files under `summaries/annotation_quality/` if working from fresh outputs. Cross-accession EDTA summary comparison and visual interpretation of dotplots and gene models are manual. The library-level TEsorter launcher classifies the whole library in one run. Separate Copia and Gypsy runs from the course exercise require manual subsetting.
