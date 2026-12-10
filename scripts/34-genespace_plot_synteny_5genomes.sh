#!/bin/bash
#SBATCH --job-name=genespace_plot_synteny_5genomes
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-11
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Plot synteny from the completed five-genome GENESPACE analysis.
# Run only after 31-genespace_orthology_synteny_5genomes.sh succeeds.
# The linked R script also copies the figures to summaries/.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

GENESPACE_DIR="$WORKDIR/output/comparisons/GENESPACE/GENESPACE_5genomes"
GENESPACE_SIF="$COURSEDIR/containers/genespace_latest.sif"
RSCRIPT="$WORKDIR/scripts/34-genespace_plot_synteny_5genomes.R"

test -s "$GENESPACE_DIR/results/gsParams.rda"
test -s "$GENESPACE_SIF"
test -s "$RSCRIPT"

# Provide temporary storage for R.
TMPDIR="$GENESPACE_DIR/plot_synteny_R_tmp"
mkdir -p "$TMPDIR"

cd "$WORKDIR"

apptainer exec --cleanenv \
    --bind /data --bind "$WORKDIR" \
    --bind "$TMPDIR":/temp \
    --env TMPDIR=/temp \
    --pwd "$WORKDIR" \
    "$GENESPACE_SIF" \
    Rscript "$RSCRIPT"