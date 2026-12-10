#!/bin/bash
#SBATCH --job-name=extract_longest_sequences
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-04
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Select one longest protein and transcript per gene using R.
# Prepare FASTA files for BUSCO and longest proteins for GENESPACE.
# This job does not run BUSCO.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026
FINALDIR="$WORKDIR/output/MAKER/final"
CONTAINER="$COURSEDIR/containers/Annotation_analysis_R4.4.sif"

test -s "$FINALDIR/assembly.all.maker.proteins.fasta.renamed.filtered.fasta"
test -s "$FINALDIR/assembly.all.maker.transcripts.fasta.renamed.filtered.fasta"
test -s "$WORKDIR/scripts/23-extract_longest_sequences.R"

apptainer exec --cleanenv \
    --bind "$WORKDIR" --bind "$COURSEDIR" \
    --pwd "$FINALDIR" \
    "$CONTAINER" \
    Rscript --vanilla \
    "$WORKDIR/scripts/23-extract_longest_sequences.R"