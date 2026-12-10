#!/bin/bash
#SBATCH --job-name=process_pangenome_5genomes
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Process GENESPACE results for the five-genome analysis.
# Run the course R script adapted to Altai_5.
# Results: GENESPACE_5genomes/process_pangenome/plots/ and tables/.
# Run this script only after 31-genespace_orthology_synteny_5genomes.sh
# has completed successfully. It requires the GENESPACE pan-gene table.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

GENESPACE_DIR="$WORKDIR/output/comparisons/GENESPACE/GENESPACE_5genomes"
ANALYSIS_SIF="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"
RSCRIPT="$WORKDIR/scripts/32-genespace_process_pangenome_5genomes.R"

# Check the required input, R script and container.
test -s "$GENESPACE_DIR/pangenes/TAIR10_pangenes.txt.gz"
test -s "$RSCRIPT"
test -s "$ANALYSIS_SIF"

# Provide temporary storage for R.
TMPDIR="$GENESPACE_DIR/process_pangenome_R_tmp"
mkdir -p "$TMPDIR"

cd "$WORKDIR"

apptainer exec --cleanenv \
    --bind /data --bind "$WORKDIR" \
    --bind "$TMPDIR":/temp \
    --env TMPDIR=/temp \
    --pwd "$WORKDIR" \
    "$ANALYSIS_SIF" \
    Rscript "$RSCRIPT"