library(tidyverse)

# ============================================================================
# Settings: read existing summaries without rerunning BUSCO
# ============================================================================

workdir <- "/data/users/srais/genome_annotation_course"

input_dir <- file.path(workdir, "summaries/annotation_quality")
plot_dir <- file.path(workdir, "plots/MAKER_quality")
summary_plot_dir <- file.path(input_dir, "plots")

inputs <- c(
  Proteins = file.path(
    input_dir,
    "short_summary.specific.brassicales_odb10.busco_proteins.txt"
  ),
  Transcripts = file.path(
    input_dir,
    "short_summary.specific.brassicales_odb10.busco_transcripts.txt"
  )
)

stopifnot(all(file.exists(inputs)))

dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(summary_plot_dir, recursive = TRUE, showWarnings = FALSE)

# ============================================================================
# Read counts from the existing BUSCO reports
# ============================================================================

read_busco <- function(path, sample_name) {
  lines <- readLines(path, warn = FALSE)

  extract_count <- function(label) {
    matched <- lines[
      grepl(label, lines, fixed = TRUE) &
        grepl("^\\s*[0-9]+\\s+", lines)
    ]

    if (length(matched) != 1L) {
      stop("Could not identify a unique count for: ", label)
    }

    as.integer(sub("^\\s*([0-9]+).*", "\\1", matched))
  }

  counts <- c(
    S = extract_count("Complete and single-copy BUSCOs (S)"),
    D = extract_count("Complete and duplicated BUSCOs (D)"),
    F = extract_count("Fragmented BUSCOs (F)"),
    M = extract_count("Missing BUSCOs (M)")
  )

  total <- extract_count("Total BUSCO groups searched")
  complete <- extract_count("Complete BUSCOs (C)")

  stopifnot(
    total > 0,
    sum(counts) == total,
    counts[["S"]] + counts[["D"]] == complete
  )

  tibble(
    sample = sample_name,
    category = names(counts),
    count = unname(counts),
    total = total,
    percent = 100 * unname(counts) / total
  )
}

busco <- bind_rows(
  lapply(names(inputs), function(sample_name) {
    read_busco(inputs[[sample_name]], sample_name)
  })
)

# Save exact counts and calculated percentages.
write_tsv(
  busco,
  file.path(input_dir, "BUSCO_completeness_table.tsv")
)

busco <- busco %>%
  mutate(
    sample = factor(
      sample,
      levels = c("Transcripts", "Proteins")
    ),
    category = factor(
      category,
      levels = c("S", "D", "F", "M")
    )
  )

# ============================================================================
# Prepare count labels and the percentage table
# ============================================================================

details <- busco %>%
  mutate(category = as.character(category)) %>%
  select(sample, category, count, total) %>%
  pivot_wider(
    names_from = category,
    values_from = count
  ) %>%
  mutate(
    C = S + D,
    label = sprintf(
      "C:%d [S:%d, D:%d], F:%d, M:%d, n:%d",
      C, S, D, F, M, total
    )
  )

details <- details[
  match(c("Proteins", "Transcripts"), as.character(details$sample)),
]

percentage_table <- details %>%
  transmute(
    Dataset = as.character(sample),
    `Complete (C)` = sprintf("%.1f%%", 100 * C / total),
    `Single-copy (S)` = sprintf("%.1f%%", 100 * S / total),
    `Duplicated (D)` = sprintf("%.1f%%", 100 * D / total),
    `Fragmented (F)` = sprintf("%.1f%%", 100 * F / total),
    `Missing (M)` = sprintf("%.1f%%", 100 * M / total)
  )

write_tsv(
  percentage_table,
  file.path(input_dir, "BUSCO_percentage_summary.tsv")
)

# ============================================================================
# Plot: two bars, contrasting colours, black axes, no grid
# ============================================================================

p <- ggplot(
  busco,
  aes(x = sample, y = percent, fill = category)
) +
  geom_col(
    width = 0.55,
    position = position_stack(reverse = TRUE)
  ) +
  geom_text(
    data = details,
    aes(x = sample, y = 4, label = label),
    inherit.aes = FALSE,
    hjust = 0,
    colour = "white",
    fontface = "bold",
    size = 3.8
  ) +
  coord_flip() +
  scale_y_continuous(
    breaks = seq(0, 100, 20),
    limits = c(0, 100),
    expand = expansion(mult = c(0, 0))
  ) +
  scale_fill_manual(
    values = c(
      S = "#0072B2",
      D = "#E69F00",
      F = "#A23B8E",
      M = "#009E73"
    ),
    breaks = c("S", "D", "F", "M"),
    labels = c(
      "Complete, single-copy (S)",
      "Complete, duplicated (D)",
      "Fragmented (F)",
      "Missing (M)"
    ),
    drop = FALSE
  ) +
  labs(
    x = NULL,
    y = "BUSCO (%)",
    fill = NULL
  ) +
  guides(
    fill = guide_legend(nrow = 1, byrow = TRUE)
  ) +
  theme_classic(base_size = 12) +
  theme(
    legend.position = "top",
    legend.text = element_text(size = 10),
    legend.key.size = grid::unit(0.4, "cm"),
    axis.text = element_text(colour = "black"),
    axis.line = element_line(
      colour = "black",
      linewidth = 0.6
    ),
    axis.ticks = element_line(
      colour = "black",
      linewidth = 0.6
    ),
    panel.grid = element_blank(),
    plot.margin = margin(5, 15, 8, 8),
    plot.background = element_rect(
      fill = "white",
      colour = NA
    )
  )

# ============================================================================
# Draw a compact percentage table using base grid
# ============================================================================

table_values <- rbind(
  names(percentage_table),
  as.matrix(percentage_table)
)

column_widths <- c(0.15, 0.17, 0.18, 0.18, 0.17, 0.15)
column_edges <- c(0, cumsum(column_widths))
column_centres <- head(column_edges, -1) + column_widths / 2

row_height <- 1 / nrow(table_values)
table_parts <- list()

for (i in seq_len(nrow(table_values))) {
  row_y <- 1 - (i - 0.5) * row_height

  for (j in seq_len(ncol(table_values))) {
    table_parts[[length(table_parts) + 1L]] <- grid::rectGrob(
      x = column_centres[j],
      y = row_y,
      width = column_widths[j],
      height = row_height,
      gp = grid::gpar(
        fill = if (i == 1) "#EEEEEE" else "white",
        col = "#777777",
        lwd = 0.6
      )
    )

    table_parts[[length(table_parts) + 1L]] <- grid::textGrob(
      table_values[i, j],
      x = column_centres[j],
      y = row_y,
      gp = grid::gpar(
        fontsize = 10,
        fontface = if (i == 1) "bold" else "plain"
      )
    )
  }
}

table_grob <- grid::gTree(
  children = do.call(grid::gList, table_parts)
)

# ============================================================================
# Assemble one landscape A4 page
# ============================================================================

title_grob <- grid::textGrob(
  "BUSCO completeness of the Altai_5 annotation",
  x = 0.5,
  y = 0.955,
  gp = grid::gpar(
    fontsize = 19,
    fontface = "bold"
  )
)

notes_grob <- grid::textGrob(
  paste(
    "brassicales_odb10 | 4,596 reference groups | Longest sequence per gene",
    "Bar labels show counts; the table shows percentages.",
    "Complete (C) = single-copy (S) + duplicated (D).",
    sep = "\n"
  ),
  x = 0.055,
  y = 0.085,
  just = c("left", "top"),
  gp = grid::gpar(
    fontsize = 10,
    lineheight = 1.3
  )
)

figure <- grid::gTree(
  children = grid::gList(
    title_grob,

    grid::grobTree(
      ggplotGrob(p),
      vp = grid::viewport(
        x = 0.5,
        y = 0.61,
        width = 0.96,
        height = 0.61
      )
    ),

    grid::grobTree(
      table_grob,
      vp = grid::viewport(
        x = 0.52,
        y = 0.205,
        width = 0.90,
        height = 0.14
      )
    ),

    notes_grob
  )
)

# ============================================================================
# Save PDF and PNG, then copy both into summaries
# ============================================================================

for (extension in c("pdf", "png")) {
  filename <- paste0(
    "02_BUSCO_completeness_detailed.",
    extension
  )

  destination <- file.path(plot_dir, filename)

  ggsave(
    filename = destination,
    plot = figure,
    width = 11.69,
    height = 8.27,
    units = "in",
    dpi = 300,
    bg = "white"
  )

  stopifnot(file.copy(
    from = destination,
    to = file.path(summary_plot_dir, filename),
    overwrite = TRUE
  ))
}

print(percentage_table)
message("BUSCO figures saved in: ", plot_dir)
message("Copies saved in: ", summary_plot_dir)