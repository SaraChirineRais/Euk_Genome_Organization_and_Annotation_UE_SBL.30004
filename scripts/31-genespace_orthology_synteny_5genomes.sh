#!/bin/bash
#SBATCH --job-name=genespace_5genomes
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=20
#SBATCH --mem=64G
#SBATCH --time=02:00:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# =============================================================================
# Script: 31-genespace_orthology_synteny_5genomes.sh
#
# Run the linked R script in the course GENESPACE container.
# Genomes: Altai_5, TAIR10, Kar_1, Are_6 and Etna_2.
#
# R script:
#   scripts/31-genespace_orthology_synteny_5genomes.R
#
# Input and results directory:
#   output/comparisons/GENESPACE/GENESPACE_5genomes/
# =============================================================================

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

GENESPACE_DIR="$WORKDIR/output/comparisons/GENESPACE/GENESPACE_5genomes"
GENESPACE_SIF="$COURSEDIR/containers/genespace_latest.sif"
RSCRIPT="$WORKDIR/scripts/31-genespace_orthology_synteny_5genomes.R"

# Check that the R script and container are available.
test -s "$RSCRIPT"
test -s "$GENESPACE_SIF"

# Check the five prepared BED/FASTA pairs.
for genome in Altai_5 TAIR10 Kar_1 Are_6 Etna_2; do
    test -s "$GENESPACE_DIR/bed/${genome}.bed"
    test -s "$GENESPACE_DIR/peptide/${genome}.fa"
done

# Provide temporary storage for R parallel workers.
TMPDIR="$GENESPACE_DIR/R_tmp"
mkdir -p "$TMPDIR"

cd "$WORKDIR"

# Run the R script and supply the analysis directory as an argument.
apptainer exec --cleanenv \
    --bind /data --bind "$WORKDIR" \
    --bind "$TMPDIR":/temp \
    --env TMPDIR=/temp \
    --pwd "$WORKDIR" \
    "$GENESPACE_SIF" \
    Rscript "$RSCRIPT" "$GENESPACE_DIR"