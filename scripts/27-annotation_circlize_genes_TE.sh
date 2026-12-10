#!/bin/bash
#SBATCH --job-name=annotation_circlize_genes_TE
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=01:00:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-04
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Run the R script that plots TE and gene density with circlize.
# Output: plots/TE_density/06-Gene_TE_density.pdf

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026
CONTAINER="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"
RSCRIPT="$WORKDIR/scripts/27-annotation_circlize_genes_TE.R"

test -s "$RSCRIPT"
test -s "$CONTAINER"

apptainer exec --cleanenv \
    --bind "$WORKDIR" --bind "$COURSEDIR" \
    --pwd "$WORKDIR" \
    "$CONTAINER" \
    Rscript --vanilla "$RSCRIPT"