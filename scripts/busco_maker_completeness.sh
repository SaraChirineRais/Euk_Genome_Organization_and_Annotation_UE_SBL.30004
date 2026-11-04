#!/bin/bash
#SBATCH --job-name=busco_maker_completeness
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=03:00:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-04
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Assess the completeness of the filtered MAKER annotation using BUSCO.
# Use one longest protein and transcript per gene.
# Run the protein and transcript analyses sequentially.
# Results are written to output/MAKER/final/busco_proteins
# and output/MAKER/final/busco_transcripts.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
FINALDIR="$WORKDIR/output/MAKER/final"

PROTEINS="$FINALDIR/assembly.all.maker.proteins.fasta.renamed.longest.fasta"
TRANSCRIPTS="$FINALDIR/assembly.all.maker.transcripts.fasta.renamed.longest.fasta"

test -s "$PROTEINS"
test -s "$TRANSCRIPTS"

cd "$FINALDIR"

module load BUSCO/5.4.2-foss-2021a
export PYTHONNOUSERSITE=1

# Assess conserved genes using predicted proteins.
busco \
    -i "$PROTEINS" \
    -l brassicales_odb10 \
    -o busco_proteins \
    -m proteins \
    -c "$SLURM_CPUS_PER_TASK"

# Assess conserved genes using predicted transcripts.
busco \
    -i "$TRANSCRIPTS" \
    -l brassicales_odb10 \
    -o busco_transcripts \
    -m transcriptome \
    -c "$SLURM_CPUS_PER_TASK"