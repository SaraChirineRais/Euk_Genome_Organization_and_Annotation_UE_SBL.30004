#!/usr/bin/env bash
#SBATCH --job-name=plot_busco_completeness
#SBATCH --partition=pibu_el8
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:30:00
#SBATCH --output=/data/users/srais/genome_annotation_course/logs/%x_%j.out
#SBATCH --error=/data/users/srais/genome_annotation_course/logs/%x_%j.err

set -euo pipefail

WORKDIR="/data/users/srais/genome_annotation_course"
COURSEDIR="/data/courses/genome_annotation_resources/2026"
IMAGE="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"
R_SCRIPT="$WORKDIR/scripts/25-plot_busco_completeness.R"

test -f "$IMAGE"
test -f "$R_SCRIPT"

cd "$WORKDIR"

apptainer exec --cleanenv \
    --bind "$WORKDIR:$WORKDIR" \
    --bind "$COURSEDIR:$COURSEDIR" \
    --pwd "$WORKDIR" \
    "$IMAGE" \
    Rscript --vanilla "$R_SCRIPT"