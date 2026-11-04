#!/bin/bash
#SBATCH --job-name=genespace_prepare_inputs
#SBATCH --partition=pibu_el8
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=00:30:00
#SBATCH --account=class-sbl-30004-ws-2026
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# Prepare and validate BED/FASTA pairs for five genomes.
# Genomes: Altai_5, TAIR10, Kar_1, Are_6 and Etna_2.
# Output: output/comparisons/GENESPACE/GENESPACE_5genomes/
# Reserve a separate directory for a future six-genome analysis.
# This script does not run GENESPACE or modify the source files.

set -euo pipefail

WORKDIR=/data/users/srais/genome_annotation_course
COURSEDIR=/data/courses/genome_annotation_resources/2026

Accession=Altai_5
FINALDIR="$WORKDIR/output/MAKER/final"
GENES="$FINALDIR/filtered.genes.renamed.gff3"
LONGEST_PROTEINS="$FINALDIR/assembly.all.maker.proteins.fasta.renamed.longest.fasta"

GENESPACE_ROOT="$WORKDIR/output/comparisons/GENESPACE"
GENESPACE_DIR="$GENESPACE_ROOT/GENESPACE_5genomes"
REFERENCE_DIR="$COURSEDIR/data/Lian_et_al/GENESPACE"

# Check all input files before preparing the outputs.
test -s "$GENES"
test -s "$LONGEST_PROTEINS"
test -s "$COURSEDIR/data/TAIR10.bed"
test -s "$COURSEDIR/data/TAIR10.fa"

for other in Kar_1 Are_6 Etna_2; do
    test -s "$REFERENCE_DIR/bed/${other}.bed"
    test -s "$REFERENCE_DIR/peptide/${other}.fa"
done

# Create the directories for the five-genome analysis.
mkdir -p "$GENESPACE_DIR/bed" \
         "$GENESPACE_DIR/peptide" \
         "$GENESPACE_DIR/tmp"

# Reserve a directory for the future six-genome analysis.
mkdir -p "$GENESPACE_ROOT/GENESPACE_6genomes"

# Extract gene features from the filtered MAKER annotation.
grep -P "\tgene\t" "$GENES" \
    > "$GENESPACE_DIR/temp_genes.gff3"

# Create BED coordinates: scaffold, start, end and gene ID.
# Convert the GFF3 start to a zero-based BED start.
awk 'BEGIN {OFS="\t"}
{
    split($9, a, ";")
    split(a[1], b, "=")
    print $1, $4-1, $5, b[2]
}' "$GENESPACE_DIR/temp_genes.gff3" \
    > "$GENESPACE_DIR/bed/${Accession}.bed"

# Remove descriptions and transcript suffixes from protein headers.
sed '/^>/s/ .*//' "$LONGEST_PROTEINS" |
    sed '/^>/s/-R[A-Z]*$//' \
    > "$GENESPACE_DIR/peptide/${Accession}.fa"

# Copy the prepared TAIR10 reference pair.
cp "$COURSEDIR/data/TAIR10.bed" \
    "$GENESPACE_DIR/bed/TAIR10.bed"

cp "$COURSEDIR/data/TAIR10.fa" \
    "$GENESPACE_DIR/peptide/TAIR10.fa"

# Copy the three selected accession pairs.
for other in Kar_1 Are_6 Etna_2; do
    cp "$REFERENCE_DIR/bed/${other}.bed" \
        "$GENESPACE_DIR/bed/${other}.bed"

    cp "$REFERENCE_DIR/peptide/${other}.fa" \
        "$GENESPACE_DIR/peptide/${other}.fa"
done

# Validate identifiers for each genome.
for genome in Altai_5 TAIR10 Kar_1 Are_6 Etna_2; do

    BED="$GENESPACE_DIR/bed/${genome}.bed"
    FASTA="$GENESPACE_DIR/peptide/${genome}.fa"
    PREFIX="$GENESPACE_DIR/tmp/${genome}"

    # Check BED structure, coordinates and nonempty gene IDs.
    if ! awk -F '\t' '
        NF != 4 || $1 == "" || $4 == "" ||
        $2 !~ /^[0-9]+$/ || $3 !~ /^[0-9]+$/ ||
        $3 <= $2 {bad=1}
        END {exit bad}
    ' "$BED"; then
        echo "ERROR: Invalid BED entry for $genome" >&2
        exit 1
    fi

    cut -f4 "$BED" |
        LC_ALL=C sort > "${PREFIX}.bed_ids"

    awk '/^>/ {
        sub(/^>/, "")
        sub(/[[:space:]].*$/, "")
        print
    }' "$FASTA" |
        LC_ALL=C sort > "${PREFIX}.fasta_ids"

    test -s "${PREFIX}.bed_ids"
    test -s "${PREFIX}.fasta_ids"

    if grep -q '^$' "${PREFIX}.fasta_ids"; then
        echo "ERROR: Empty FASTA ID for $genome" >&2
        exit 1
    fi

    uniq -d "${PREFIX}.bed_ids" \
        > "${PREFIX}.bed_duplicates"

    uniq -d "${PREFIX}.fasta_ids" \
        > "${PREFIX}.fasta_duplicates"

    if [ -s "${PREFIX}.bed_duplicates" ] ||
       [ -s "${PREFIX}.fasta_duplicates" ]; then
        echo "ERROR: Duplicate IDs for $genome" >&2
        exit 1
    fi

    LC_ALL=C comm -3 \
        "${PREFIX}.bed_ids" \
        "${PREFIX}.fasta_ids" \
        > "${PREFIX}.id_differences"

    if [ -s "${PREFIX}.id_differences" ]; then
        echo "ERROR: BED and FASTA IDs differ for $genome" >&2
        exit 1
    fi

    echo "$genome: matching BED/FASTA IDs; no duplicates."
    echo "Number of genes: $(wc -l < "${PREFIX}.bed_ids")"
done

echo "GENESPACE inputs prepared and validated in: $GENESPACE_DIR"