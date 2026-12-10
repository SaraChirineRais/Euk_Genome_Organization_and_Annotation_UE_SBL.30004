# =============================================================================
# Script: 34-genespace_plot_synteny_5genomes.R
#
# Plot syntenic connections using completed GENESPACE results.
# Produce an Altai_5 versus TAIR10 plot and a five-genome plot.
# Reorder scaffolds for display using synteny.
# This script does not rerun the GENESPACE analysis.
#
# Original figures: GENESPACE_5genomes/processed_riparian/
# Copies for GitHub: summaries/GENESPACE/GENESPACE_5genomes/plots/
# =============================================================================

library(GENESPACE)

library(ggplot2)

# Contrasting colors for reference chromosomes.
synteny_palette <- function(n) {
    rep(
        c(
            "#D62728",  # Red
            "#0072B2",  # Blue
            "#E69F00",  # Orange
            "#7B2CBF",  # Violet
            "#009E73",  # Green
            "#555555",  # Dark grey
            "#CC79A7"   # Pink
        ),
        length.out = n
    )
}

# White background and dark text.
white_theme <- theme(
    panel.background = element_rect(fill = "white", colour = NA),
    plot.background = element_rect(fill = "white", colour = NA),
    text = element_text(colour = "black"),
    axis.text = element_text(colour = "black")
)

WORKDIR <- "/data/users/srais/genome_annotation_course"

wd <- file.path(
    WORKDIR,
    "output/comparisons/GENESPACE/GENESPACE_5genomes"
)

focal_genome <- "Altai_5"

# Load the parameters from the completed GENESPACE run.
parameter_file <- file.path(wd, "results/gsParams.rda")
stopifnot(file.exists(parameter_file))

load(parameter_file)

if (!exists("gsParam")) {
    stop("The parameter file did not provide the expected gsParam object.")
}

# Create the output directories.
plot_dir <- file.path(wd, "processed_riparian")

summary_dir <- file.path(
    WORKDIR,
    "summaries/GENESPACE/GENESPACE_5genomes/plots"
)

dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(summary_dir, recursive = TRUE, showWarnings = FALSE)

pair_pdf <- file.path(plot_dir, "Altai_5_vs_TAIR10_synteny.pdf")
all_pdf <- file.path(plot_dir, "five_genomes_TAIR10_synteny.pdf")

# Compare Altai_5 with TAIR10.
plot_riparian(
    gsParam,
    genomeIDs = c("TAIR10", focal_genome),
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFontSize = 4,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2,
    scalePlotHeight = 1.4,
    addThemes = white_theme,
    pdfFile = pair_pdf
)

# Show all five genomes using TAIR10 as the reference.
plot_riparian(
    gsParam,
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    syntenyWeight = 1,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFontSize = 4,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2.5,
    scalePlotHeight = 1.5,
    addThemes = white_theme,
    pdfFile = all_pdf
)

# Additional presentation versions.
# Shorten scaffold labels for display only:
# ptg000004l becomes ptg4.
# Original scaffold identifiers in the data are unchanged.
short_labels <- function(x) {
    sub("^ptg0*([0-9]+)l$", "ptg\\1", x)
}

pair_readable_pdf <- file.path(
    plot_dir,
    "Altai_5_vs_TAIR10_synteny_readable.pdf"
)

all_readable_pdf <- file.path(
    plot_dir,
    "five_genomes_TAIR10_synteny_readable.pdf"
)

# Presentation version: Altai_5 versus TAIR10.
plot_riparian(
    gsParam,
    genomeIDs = c("TAIR10", focal_genome),
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFun = short_labels,
    chrLabFontSize = 7,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2,
    scalePlotHeight = 1.6,
    addThemes = white_theme,
    pdfFile = pair_readable_pdf
)

# Presentation version: all five genomes.
plot_riparian(
    gsParam,
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    syntenyWeight = 1,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFun = short_labels,
    chrLabFontSize = 7,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2.5,
    scalePlotHeight = 1.7,
    addThemes = white_theme,
    pdfFile = all_readable_pdf
)

# Additional figures with selected scaffolds reversed for display only.
# Sequence files and GENESPACE analysis results remain unchanged.
flips <- data.frame(
    genome = rep("Altai_5", 3),
    chr = c(
        "ptg000001l",
        "ptg000012l",
        "ptg000013l"
    )
)

pair_oriented_pdf <- file.path(
    plot_dir,
    "Altai_5_vs_TAIR10_synteny_oriented.pdf"
)

all_oriented_pdf <- file.path(
    plot_dir,
    "five_genomes_TAIR10_synteny_oriented.pdf"
)

# Altai_5 versus TAIR10.
plot_riparian(
    gsParam,
    genomeIDs = c("TAIR10", focal_genome),
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    invertTheseChrs = flips,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFun = short_labels,
    chrLabFontSize = 7,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2,
    scalePlotHeight = 1.6,
    addThemes = white_theme,
    pdfFile = pair_oriented_pdf
)

# All five genomes.
plot_riparian(
    gsParam,
    refGenome = "TAIR10",
    reorderBySynteny = TRUE,
    syntenyWeight = 1,
    invertTheseChrs = flips,
    palette = synteny_palette,
    braidAlpha = 0.8,
    chrLabFun = short_labels,
    chrLabFontSize = 7,
    chrFill = "grey95",
    chrBorderCol = "grey30",
    scalePlotWidth = 2.5,
    scalePlotHeight = 1.7,
    addThemes = white_theme,
    pdfFile = all_oriented_pdf
)


# Check that all six figures were produced.
figures <- c(
    pair_pdf,
    all_pdf,
    pair_readable_pdf,
    all_readable_pdf,
    pair_oriented_pdf,
    all_oriented_pdf
)

stopifnot(
    all(file.exists(figures)),
    all(file.info(figures)$size > 0)
)


# Copy the selected figures to summaries for GitHub.
copied <- file.copy(
    from = figures,
    to = summary_dir,
    overwrite = TRUE
)

if (!all(copied)) {
    stop("Could not copy all figures to the summaries directory.")
}

message("Original figures: ", plot_dir)
message("Copies for GitHub: ", summary_dir)

# Also copy the figures to the project's main plots directory.
main_plot_dir <- file.path(
    WORKDIR,
    "plots/GENESPACE/GENESPACE_5genomes"
)

dir.create(main_plot_dir, recursive = TRUE, showWarnings = FALSE)

copied_to_plots <- file.copy(
    from = figures,
    to = main_plot_dir,
    overwrite = TRUE
)

if (!all(copied_to_plots)) {stop("Could not copy all figures to the main plots directory.")}

message("Copies in plots: ", main_plot_dir)