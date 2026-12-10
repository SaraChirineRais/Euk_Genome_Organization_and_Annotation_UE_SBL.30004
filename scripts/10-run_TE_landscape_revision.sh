#!/usr/bin/env bash
#SBATCH --job-name=TE_landscape_revision
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --output=/data/users/srais/genome_annotation_course/logs/%x_%j.out
#SBATCH --error=/data/users/srais/genome_annotation_course/logs/%x_%j.err

set -euo pipefail

WORKDIR="/data/users/srais/genome_annotation_course"
COURSEDIR="/data/courses/genome_annotation_resources/2026"
CONTAINER="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"
R_SCRIPT="$WORKDIR/scripts/10-plot_TE_landscape_revision.R"

test -s "$R_SCRIPT"
test -f "$CONTAINER"

cd "$WORKDIR"

apptainer exec -C \
    --bind "$WORKDIR" \
    --bind "$COURSEDIR" \
    --pwd "$WORKDIR" \
    "$CONTAINER" \
    Rscript --vanilla "$R_SCRIPT"