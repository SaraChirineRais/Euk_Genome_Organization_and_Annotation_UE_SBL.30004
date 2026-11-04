#!/bin/bash
#SBATCH --job-name=agat_annotation_statistics
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G
#SBATCH --time=01:00:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-04
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Calculate annotation statistics using AGAT.
# Input: filtered MAKER gene annotations.
# Output: output/MAKER/final/annotation.stat

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026
FINALDIR="$WORKDIR/output/MAKER/final"
AGAT_SIF="$COURSEDIR/containers/AGAT_v1.4.1.sif"

test -s "$FINALDIR/filtered.genes.renamed.gff3"
test -s "$AGAT_SIF"

apptainer exec --cleanenv \
    --bind "$COURSEDIR" --bind "$WORKDIR" \
    --pwd "$FINALDIR" \
    "$AGAT_SIF" \
    agat_sp_statistics.pl \
    --gff filtered.genes.renamed.gff3 \
    --output annotation.stat