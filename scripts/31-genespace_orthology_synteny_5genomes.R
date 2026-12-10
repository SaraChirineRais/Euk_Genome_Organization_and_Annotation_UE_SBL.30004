# =============================================================================
# Script: 31-genespace_orthology_synteny_5genomes.R
#
# Run GENESPACE orthology and synteny analyses.
# Genomes: Altai_5, TAIR10, Kar_1, Are_6 and Etna_2.
# Input: analysis directory containing the bed and peptide folders.
# Use TAIR10 as the reference for the pan-gene table.
# Save pangenome_matrix.rds in the analysis directory.
# =============================================================================

library(GENESPACE)

# Read the analysis directory supplied by the Bash script.
args <- commandArgs(trailingOnly = TRUE)

if (length(args) != 1) {
    stop("Provide the GENESPACE working directory.")
}

wd <- args[1]

# Initialize GENESPACE using 20 CPU cores.
gpar <- init_genespace(wd = wd, path2mcscanx = "/usr/local/bin", nCores = 20)

# Run orthology and synteny analyses.
out <- run_genespace(gpar)

# Build the pan-gene table relative to TAIR10.
pangenome <- query_pangenes(
    out,
    bed = NULL,
    refGenome = "TAIR10",
    transform = TRUE,
    showArrayMem = TRUE,
    showNSOrtho = TRUE,
    maxMem2Show = Inf
)

# Save the pangenome object for downstream analyses.
saveRDS(pangenome, file = file.path(wd, "pangenome_matrix.rds"))