# Select the longest protein and transcript per gene for BUSCO.
# Start from the filtered MAKER FASTA files.
# Keep one record when several isoforms have the same length.
# Preserve the input files and the original FASTA headers.

WORKDIR <- "/data/users/srais/genome_annotation_course"
FINALDIR <- file.path(WORKDIR, "output/MAKER/final")

extract_longest <- function(input, output) {

    stopifnot(file.exists(input))

    # Read the FASTA file and locate sequence headers.
    lines <- readLines(input, warn = FALSE)
    lines <- lines[nzchar(lines)]

    starts <- which(startsWith(lines, ">"))
    stopifnot(length(starts) > 0, starts[1] == 1)

    ends <- c(starts[-1] - 1L, length(lines))
    stopifnot(all(ends > starts))

    headers <- lines[starts]
    ids <- sub(" .*", "", substring(headers, 2))

    # MAKER isoforms end with -RA, -RB, etc.
    stopifnot(
        !anyDuplicated(ids),
        all(grepl("-R[A-Z]+$", ids))
    )

    genes <- sub("-R[A-Z]+$", "", ids)

    # Reconstruct each sequence and measure its length.
    sequences <- vapply(
        seq_along(starts),
        function(i) {
            paste0(
                trimws(lines[seq.int(starts[i] + 1L, ends[i])]),
                collapse = ""
            )
        },
        character(1)
    )

    lengths <- nchar(sequences)
    stopifnot(all(lengths > 0))

    # Sort by gene and decreasing length.
    # For equal lengths, keep the first record in the input.
    ranked <- order(genes, -lengths, seq_along(ids))
    selected <- ranked[!duplicated(genes[ranked])]
    selected <- sort(selected)

    # Write one FASTA record per gene.
    writeLines(as.vector(rbind(headers[selected], sequences[selected])), output)

    message("Input: ", basename(input))
    message("Input sequences: ", length(ids))
    message("Selected genes: ", length(selected))
    message("Output: ", output)
}

extract_longest(
    file.path(FINALDIR, "assembly.all.maker.proteins.fasta.renamed.filtered.fasta"),
    file.path(FINALDIR, "assembly.all.maker.proteins.fasta.renamed.longest.fasta")
)

extract_longest(
    file.path(FINALDIR, "assembly.all.maker.transcripts.fasta.renamed.filtered.fasta"),
    file.path(FINALDIR, "assembly.all.maker.transcripts.fasta.renamed.longest.fasta")
)