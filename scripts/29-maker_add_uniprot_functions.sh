#!/bin/bash
#SBATCH --job-name=maker_add_uniprot_functions
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G
#SBATCH --time=01:00:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --reservation=class-sbl-30004-2026-11-11
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# =============================================================================
# Script: 29-maker_add_uniprot_functions.sh
#
# Add UniProt functional descriptions to copies of MAKER annotations.
# Use existing BLASTp best hits and the corrected UniProt reference FASTA.
# Run after 28-blastp_protein_comparisons.sh has completed successfully.
# No BLAST rerun is required.
#
# Outputs:
#   output/comparisons/maker_proteins.filtered.Uniprot.fasta
#   output/comparisons/filtered.genes.Uniprot.gff3
#
# Input files are preserved.
# =============================================================================

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

FINALDIR="$WORKDIR/output/MAKER/final"
OUTDIR="$WORKDIR/output/comparisons"

PROTEINS="$FINALDIR/assembly.all.maker.proteins.fasta.renamed.filtered.fasta"
GENES="$FINALDIR/filtered.genes.renamed.gff3"
BESTHITS="$OUTDIR/blastp_uniprot.besthits.tsv"

# Corrected reference: FASTA identifiers match the BLAST subject identifiers.
UNIPROT="$COURSEDIR/data/uniprot_renamed/uniprot_viridiplantae_reviewed.fa"

MAKER_SIF="$COURSEDIR/containers/MAKER_3.01.03.sif"

# Check that all required files are readable and not empty.
for input_file in "$PROTEINS" "$GENES" "$BESTHITS" "$UNIPROT" "$MAKER_SIF"; do
    test -r "$input_file"
    test -s "$input_file"
done

mkdir -p "$OUTDIR/tmp"
cd "$OUTDIR"

# Add UniProt descriptions to a new protein FASTA.
apptainer exec --cleanenv --env TMPDIR=/tmp \
    --bind /data --bind "$WORKDIR" \
    --bind "$OUTDIR/tmp":/tmp \
    --pwd "$OUTDIR" "$MAKER_SIF" \
    maker_functional_fasta "$UNIPROT" "$BESTHITS" "$PROTEINS" \
    > "$OUTDIR/maker_proteins.filtered.Uniprot.fasta"

# Add UniProt descriptions to a new gene annotation GFF3.
apptainer exec --cleanenv --env TMPDIR=/tmp \
    --bind /data --bind "$WORKDIR" \
    --bind "$OUTDIR/tmp":/tmp \
    --pwd "$OUTDIR" "$MAKER_SIF" \
    maker_functional_gff "$UNIPROT" "$BESTHITS" "$GENES" \
    > "$OUTDIR/filtered.genes.Uniprot.gff3"

# Check that both output files were produced.
test -s "$OUTDIR/maker_proteins.filtered.Uniprot.fasta"
test -s "$OUTDIR/filtered.genes.Uniprot.gff3"

echo "UniProt annotation commands completed."
echo "Protein output: $OUTDIR/maker_proteins.filtered.Uniprot.fasta"
echo "Gene output: $OUTDIR/filtered.genes.Uniprot.gff3"

# Save a compact report for GitHub.
SUMMARYDIR="$WORKDIR/summaries/functional_annotation"
mkdir -p "$SUMMARYDIR"

SUMMARY="$SUMMARYDIR/UniProt_annotation_summary.txt"

{
    echo "UniProt annotation summary"
    echo "Date: $(date -I)"
    echo
    echo "Protein input: $PROTEINS"
    echo "BLAST best hits: $BESTHITS"
    echo "UniProt reference: $UNIPROT"
    echo

    # Count input proteins with at least one retained UniProt BLAST hit.
    awk '
        NR == FNR {
            hits[$1] = 1
            next
        }
        /^>/ {
            id = substr($0, 2)
            sub(/[[:space:]].*$/, "", id)
            total++
            if (id in hits) matched++
        }
        END {
            printf "Total filtered proteins: %d\n", total
            printf "Proteins with a UniProt BLAST hit: %d\n", matched
            printf "Proteins without a UniProt BLAST hit: %d\n",
                   total - matched
            if (total > 0) {
                printf "Percentage with a UniProt BLAST hit: %.2f%%\n",
                       100 * matched / total
            }
        }
    ' "$BESTHITS" "$PROTEINS"

    echo
    echo "Protein output: $OUTDIR/maker_proteins.filtered.Uniprot.fasta"
    echo "Gene output: $OUTDIR/filtered.genes.Uniprot.gff3"
    echo
    echo "BLAST matches suggest possible functions; they do not validate them."
    echo "Description transfer should also be checked in the output files."
} > "$SUMMARY"

echo "Summary saved to: $SUMMARY"