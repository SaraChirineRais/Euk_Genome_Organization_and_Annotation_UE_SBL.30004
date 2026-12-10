#!/bin/bash
#SBATCH --job-name=plot_pangenome_frequency_5genomes
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Create a readable presence-frequency figure from existing GENESPACE results.
# Run after the five-genome GENESPACE analysis has completed successfully.
# Do not rerun GENESPACE or modify the input table.
# Save new PDF/PNG figures, copies in summaries, and numerical summary tables.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

RSCRIPT="$WORKDIR/scripts/33-plot_pangenome_frequency_5genomes.R"
CONTAINER="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"
GENESPACE_DIR="$WORKDIR/output/comparisons/GENESPACE/GENESPACE_5genomes"

test -s "$RSCRIPT"
test -s "$CONTAINER"
test -s "$GENESPACE_DIR/pangenes/TAIR10_pangenes.txt.gz"

apptainer exec --cleanenv \
    --bind "$WORKDIR" --bind "$COURSEDIR" \
    --pwd "$WORKDIR" \
    "$CONTAINER" \
    Rscript --vanilla "$RSCRIPT"