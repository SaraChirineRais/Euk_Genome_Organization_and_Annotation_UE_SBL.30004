# =============================================================================
# Script: 33-plot_pangenome_frequency_5genomes.R
#
# Create a readable presence-frequency plot from existing GENESPACE results.
# Preserve the calculations and reference-position filter of the course script.
# Count positional pan-gene entries (pgID), not individual genes.
# Do not rerun GENESPACE or modify input files.
#
# Figures:
#   plots/GENESPACE/GENESPACE_5genomes/pangenome_presence_frequency_clean.pdf
#   plots/GENESPACE/GENESPACE_5genomes/pangenome_presence_frequency_clean.png
#
# Copies and summary tables:
#   summaries/GENESPACE/GENESPACE_5genomes/
# =============================================================================

library(tidyverse)

WORKDIR <- "/data/users/srais/genome_annotation_course"

wd <- file.path(
    WORKDIR,
    "output/comparisons/GENESPACE/GENESPACE_5genomes"
)

input_file <- file.path(
    wd,
    "pangenes/TAIR10_pangenes.txt.gz"
)

plot_dir <- file.path(
    WORKDIR,
    "plots/GENESPACE/GENESPACE_5genomes"
)

summary_dir <- file.path(
    WORKDIR,
    "summaries/GENESPACE/GENESPACE_5genomes"
)

summary_plot_dir <- file.path(summary_dir, "plots")

stopifnot(file.exists(input_file))

# Read the table and retain the reference-position filter from the course.
pg <- read_tsv(
    input_file,
    show_col_types = FALSE,
    progress = FALSE
) %>%
    filter(!is.na(interpOrd))

expected_genomes <- c(
    "Altai_5", "TAIR10", "Kar_1", "Are_6", "Etna_2"
)

genomes <- sort(unique(pg$genome))
n_genomes <- length(genomes)

if (!setequal(genomes, expected_genomes)) {
    stop("The genomes in the input do not match the expected five genomes.")
}

# Count distinct recorded genes per entry and genome.
genes <- pg %>%
    filter(!is.na(id), nzchar(id)) %>%
    distinct(pgID, genome, id)

counts <- genes %>%
    count(pgID, genome, name = "copies")

# Include entry/genome combinations with no recorded gene.
all_combinations <- expand_grid(
    pgID = unique(pg$pgID),
    genome = genomes
)

counts <- all_combinations %>%
    left_join(counts, by = c("pgID", "genome")) %>%
    mutate(copies = replace_na(copies, 0L))

# Presence depends on whether a genome has at least one recorded gene.
# Several copies in one genome still count as presence in one genome.
entries <- counts %>%
    group_by(pgID) %>%
    summarise(
        n_present = sum(copies > 0),
        .groups = "drop"
    ) %>%
    mutate(
        category = case_when(
            n_present == 0 ~ "No recorded match",
            n_present == n_genomes ~ "Core",
            n_present == 1 ~ "Accession-specific",
            TRUE ~ "Accessory"
        )
    )

# Count entries in each presence class.
frequency <- entries %>%
    count(n_present, name = "pan_gene_entries") %>%
    complete(
        n_present = 0:n_genomes,
        fill = list(pan_gene_entries = 0L)
    ) %>%
    mutate(
        category = case_when(
            n_present == 0 ~ "No recorded match",
            n_present == n_genomes ~ "Core",
            n_present == 1 ~ "Accession-specific",
            TRUE ~ "Accessory"
        )
    )

# The five displayed bars describe entries present in at least one genome.
# Keep any zero-presence entries in the saved tables and report their number.
zero_entries <- frequency %>%
    filter(n_present == 0) %>%
    pull(pan_gene_entries)

plot_data <- frequency %>%
    filter(n_present > 0) %>%
    mutate(
        category = factor(
            category,
            levels = c("Accession-specific", "Accessory", "Core")
        )
    )

category_summary <- entries %>%
    count(category, name = "pan_gene_entries")

message("Genomes compared:")
print(genomes)

message("Frequency of pan-gene entry presence:")
print(frequency)

message("Entries with no recorded match: ", zero_entries)

# Create output directories.
for (directory in c(plot_dir, summary_dir, summary_plot_dir)) {
    dir.create(directory, recursive = TRUE, showWarnings = FALSE)
}

# Save numerical results and their definitions.
write_tsv(
    frequency,
    file.path(summary_dir, "pangenome_presence_frequency_clean.tsv")
)

write_tsv(
    category_summary,
    file.path(summary_dir, "pangenome_presence_categories_clean.tsv")
)

writeLines(
    c(
        "GENESPACE presence-frequency summary",
        paste("Genomes:", paste(genomes, collapse = ", ")),
        "Unit: positional pan-gene entry (pgID), not individual gene.",
        "Input filter: interpOrd is not missing, as in the course script.",
        "Presence: at least one valid recorded gene ID in a genome.",
        "Gene flags: all recorded flags retained after the position filter.",
        "Accession-specific: present in one of the five genomes, not necessarily Altai_5.",
        "Accessory: present in two to four genomes.",
        "Core: present in all five genomes.",
        paste("Zero-presence entries omitted from the figure:", zero_entries),
        "Non-detection does not by itself demonstrate biological absence.",
        paste("Input file:", input_file)
    ),
    file.path(summary_dir, "pangenome_presence_frequency_clean_notes.txt")
)

# Use contrasting colors and label every bar with its exact count.
p <- ggplot(
    plot_data,
    aes(
        x = n_present,
        y = pan_gene_entries,
        fill = category
    )
) +
    geom_col(width = 0.68) +
    geom_text(
        aes(label = scales::comma(pan_gene_entries)),
        vjust = -0.5,
        size = 4.5
    ) +
    scale_x_continuous(
        breaks = 1:n_genomes,
        labels = c(
            "1\nOne genome",
            "2\nTwo genomes",
            "3\nThree genomes",
            "4\nFour genomes",
            "5\nAll genomes"
        )
    ) +
    scale_y_continuous(
        labels = scales::label_comma(),
        expand = expansion(mult = c(0, 0.14))
    ) +
    scale_fill_manual(
        values = c(
            "Accession-specific" = "#B23A9B",
            "Accessory" = "#0072B2",
            "Core" = "#00875A"
        ),
        drop = FALSE
    ) +
    labs(
        title = "Sharing of pan-gene entries across five genomes",
        subtitle = "Altai_5, TAIR10, Kar_1, Are_6 and Etna_2",
        x = "Number of genomes containing a pan-gene entry",
        y = "Number of pan-gene entries (pgID)",
        fill = NULL,
        caption = paste(
            "All recorded matches with a reference-relative position.",
            "One entry can contain several genes.",
            "Accession-specific means one of the five genomes.",
            sep = "\n"
        )
    ) +
    theme_minimal(base_size = 13) +
    theme(
        plot.title = element_text(face = "bold", size = 17),
        plot.subtitle = element_text(size = 12),
        axis.text = element_text(colour = "black"),
        panel.grid.major.x = element_blank(),
        panel.grid.minor = element_blank(),
        legend.position = "top",
        plot.caption = element_text(hjust = 0, size = 9),
        plot.background = element_rect(fill = "white", colour = NA)
    )

# Save new figures without replacing the original course figure.
for (extension in c("pdf", "png")) {

    output_file <- file.path(
        plot_dir,
        paste0("pangenome_presence_frequency_clean.", extension)
    )

    ggsave(
        filename = output_file,
        plot = p,
        width = 10,
        height = 7,
        dpi = 300,
        bg = "white"
    )

    copied <- file.copy(
        from = output_file,
        to = summary_plot_dir,
        overwrite = TRUE
    )

    if (!copied) {
        stop("Could not copy a figure to the summaries directory.")
    }
}

message("Figures saved in: ", plot_dir)
message("Copies saved in: ", summary_plot_dir)
message("Numerical summaries saved in: ", summary_dir)