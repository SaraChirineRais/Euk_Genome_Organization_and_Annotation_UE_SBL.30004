library(tidyverse)
library(data.table)

# ============================================================================
# Settings: read existing data without rerunning EDTA or parseRM
# ============================================================================

workdir <- "/data/users/srais/genome_annotation_course"

input <- file.path(
  workdir,
  "results/TE_annotation/parseRM_results",
  "ERR11437324_Altai-5.fa.mod.EDTA.RM.nonzero.out.landscape.Div.Rname.tab"
)

plot_dir <- file.path(workdir, "plots/TE_divergence")
summary_dir <- file.path(workdir, "summaries/TE_annotation")
summary_plot_dir <- file.path(summary_dir, "plots")

stems <- c(
  "02_TE_divergence_contrast",
  "03_TE_estimated_divergence_time_contrast"
)

table_path <- file.path(
  summary_dir,
  "TE_landscape_revision_data.tsv"
)

palette_path <- file.path(
  summary_dir,
  "TE_landscape_revision_colours.tsv"
)

stopifnot(file.exists(input))

# ============================================================================
# Keep all categories separately and in the same order
# ============================================================================

category_order <- c(
  "LTR/Copia",
  "LTR/Gypsy",
  "DNA/CMC-EnSpm",
  "DNA/DTC",
  "DNA/DTH",
  "DNA/DTM",
  "DNA/DTT",
  "DNA/hAT-Ac",
  "DNA/hAT-Tip100",
  "DNA/MULE-MuDR",
  "DNA/PIF-Harbinger",
  "DNA/TcMar-Pogo",
  "LINE/I-Jockey",
  "LINE/L1",
  "SINE/5S",
  "SINE?/SINE?",
  "MITE/DTH",
  "MITE/DTM",
  "MITE/DTT"
)

te_colours <- c(
  "LTR/Copia"         = "#A8CEE0",
  "LTR/Gypsy"         = "#286FA1",
  "DNA/CMC-EnSpm"     = "#B8D993",
  "DNA/DTC"           = "#397D35",
  "DNA/DTH"           = "#F1A3A0",
  "DNA/DTM"           = "#BC303A",
  "DNA/DTT"           = "#F6C47E",
  "DNA/hAT-Ac"        = "#C76B18",
  "DNA/hAT-Tip100"    = "#C9B5DB",
  "DNA/MULE-MuDR"     = "#705094",
  "DNA/PIF-Harbinger" = "#A5D9CD",
  "DNA/TcMar-Pogo"    = "#247E73",
  "LINE/I-Jockey"     = "#D8BEA5",
  "LINE/L1"           = "#655044",
  "SINE/5S"           = "#83CDE4",
  "SINE?/SINE?"       = "#A33871",
  "MITE/DTH"         = "#D6DB8A",
  "MITE/DTM"         = "#74619D",
  "MITE/DTT"         = "#BDBDBD"
)

# ============================================================================
# Read data and preserve the original exclusions
# ============================================================================

rep_table <- fread(
  input,
  skip = 1,
  header = TRUE,
  sep = "\t"
)

stopifnot(ncol(rep_table) == 53)

setnames(
  rep_table,
  c("Rname", "Rclass", "Rfam", as.character(1:50))
)

rep_table <- as_tibble(rep_table) %>%
  filter(Rfam != "unknown") %>%
  mutate(fam = paste(Rclass, Rfam, sep = "/")) %>%
  filter(!fam %in% c("DNA/Helitron", "RC/Helitron"))

present <- unique(rep_table$fam)

if (!setequal(present, category_order)) {
  stop(
    "Category list differs from the expected list.\n",
    "Unexpected: ",
    paste(setdiff(present, category_order), collapse = ", "),
    "\nAbsent: ",
    paste(setdiff(category_order, present), collapse = ", ")
  )
}

landscape <- rep_table %>%
  pivot_longer(
    cols = all_of(as.character(1:50)),
    names_to = "bin",
    values_to = "bp"
  ) %>%
  mutate(
    bin = as.integer(bin),
    bp = as.numeric(bp)
  )

stopifnot(
  all(is.finite(landscape$bp)),
  all(landscape$bp >= 0)
)

landscape <- landscape %>%
  group_by(fam, bin) %>%
  summarise(bp = sum(bp), .groups = "drop") %>%
  mutate(
    fam = factor(fam, levels = category_order),
    divergence = (bin - 0.5) / 100,
    Mbp = bp / 1e6
  )

# Course conversion: approximate divergence time.
substitution_rate <- 8.22e-9

landscape <- landscape %>%
  mutate(
    estimated_time_Myr =
      divergence / (2 * substitution_rate) / 1e6
  )

maximum_Mbp <- landscape %>%
  group_by(bin) %>%
  summarise(total = sum(Mbp), .groups = "drop") %>%
  summarise(maximum = max(total)) %>%
  pull(maximum)

stopifnot(maximum_Mbp > 0)

# ============================================================================
# Layout: right-hand legend, centred title, bold axis titles, no grid
# ============================================================================

common_theme <- theme_classic(base_size = 15) +
  theme(
    plot.title.position = "plot",
    plot.title = element_text(
      hjust = 0.5, face = "bold", size = 19,
      margin = margin(b = 12)
    ),
    axis.title = element_text(face = "bold", size = 16),
    axis.title.x = element_text(margin = margin(t = 10)),
    axis.title.y = element_text(margin = margin(r = 10)),
    axis.text = element_text(colour = "black", size = 13),
    axis.line = element_line(colour = "black", linewidth = 0.6),
    axis.ticks = element_line(colour = "black", linewidth = 0.6),
    panel.grid = element_blank(),
    legend.position = "inside",
    legend.position.inside = c(0.98, 0.97),
    legend.justification = c(1, 1),
    legend.title = element_text(face = "bold", size = 14),
    legend.text = element_text(face = "bold", size = 12),
    legend.key.height = grid::unit(0.60, "cm"),
    legend.key.width = grid::unit(0.60, "cm"),
    legend.background = element_rect(fill = "white", colour = NA),
    legend.margin = margin(4, 4, 4, 4),
    plot.margin = margin(12, 14, 12, 12),
    plot.background = element_rect(fill = "white", colour = NA)
  )


legend_guide <- guides(
  fill = guide_legend(
    ncol = 1,
    title.position = "top",
    override.aes = list(
      colour = NA,
      linewidth = 0
    )
  )
)

stacking <- position_stack(reverse = TRUE)

# ============================================================================
# Figure 1: sequence divergence
# ============================================================================

p_divergence <- ggplot(
  landscape,
  aes(x = divergence, y = Mbp, fill = fam)
) +
  geom_col(
    width = 0.009,
    position = stacking,
    colour = "white",
    linewidth = 0.10
  ) +
  scale_fill_manual(
    values = te_colours,
    limits = category_order,
    drop = FALSE
  ) +
  scale_x_continuous(
    breaks = seq(0, 0.5, 0.05),
    limits = c(0, 0.5),
    expand = expansion(mult = c(0.025, 0.02))
  ) +
  scale_y_continuous(
    limits = c(0, maximum_Mbp * 1.08),
    expand = expansion(mult = c(0.015, 0))
  ) +
  labs(
    title = "TE sequence divergence landscape — Altai_5",
    x = "Sequence divergence (proportion)",
    y = "Sequence (Mbp)",
    fill = "TE group"
  ) +
  legend_guide +
  common_theme

# ============================================================================
# Figure 2: estimated divergence time
# ============================================================================

time_bin_width <- 0.01 / (2 * substitution_rate) / 1e6

p_time <- ggplot(
  landscape,
  aes(x = estimated_time_Myr, y = Mbp, fill = fam)
) +
  geom_col(
    width = time_bin_width * 0.9,
    position = stacking,
    colour = "white",
    linewidth = 0.10
  ) +
  scale_fill_manual(
    values = te_colours,
    limits = category_order,
    drop = FALSE
  ) +
  scale_x_continuous(
    breaks = seq(0, 30, 5),
    limits = c(
      0,
      0.5 / (2 * substitution_rate) / 1e6
    ),
    expand = expansion(mult = c(0.025, 0.02))
  ) +
  scale_y_continuous(
    limits = c(0, maximum_Mbp * 1.08),
    expand = expansion(mult = c(0.015, 0))
  ) +
  labs(
    title = "TE landscape — estimated divergence time",
    x = "Estimated divergence time (Myr)",
    y = "Sequence (Mbp)",
    fill = "TE group"
  ) +
  legend_guide +
  common_theme

# ============================================================================
# Save each figure on one landscape A4 page.
# Replace revision outputs only; preserve the original figure.
# ============================================================================

dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(summary_plot_dir, recursive = TRUE, showWarnings = FALSE)

plots <- list(p_divergence, p_time)

for (i in seq_along(plots)) {
  for (extension in c("pdf", "png")) {
    filename <- paste0(stems[i], ".", extension)
    destination <- file.path(plot_dir, filename)

    ggsave(
      filename = destination,
      plot = plots[[i]],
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
}

write_tsv(landscape, table_path)

write_tsv(
  tibble(
    TE_group = category_order,
    colour = unname(te_colours[category_order])
  ),
  palette_path
)

message("Both revision figures updated.")
message("Original figure and source data were not modified.")


# ============================================================================
# Additional simplified figures
# Combine LINE categories and MITE categories only.
# Preserve all DNA categories and keep SINE/5S separate.
# ============================================================================

simplified_order <- c(
  "LTR/Copia",
  "LTR/Gypsy",
  "DNA/CMC-EnSpm",
  "DNA/DTC",
  "DNA/DTH",
  "DNA/DTM",
  "DNA/DTT",
  "DNA/hAT-Ac",
  "DNA/hAT-Tip100",
  "DNA/MULE-MuDR",
  "DNA/PIF-Harbinger",
  "DNA/TcMar-Pogo",
  "LINE",
  "SINE/5S",
  "SINE?/SINE?",
  "MITE"
)

simplified_colours <- c(
  te_colours[simplified_order[
    simplified_order %in% names(te_colours)
  ]],
  "LINE" = "#655044",
  "MITE" = "#74619D"
)

simplified <- landscape %>%
  mutate(
    TE_group = case_when(
      startsWith(as.character(fam), "LINE/") ~ "LINE",
      startsWith(as.character(fam), "MITE/") ~ "MITE",
      TRUE ~ as.character(fam)
    )
  ) %>%
  group_by(TE_group, bin) %>%
  summarise(
    bp = sum(bp),
    .groups = "drop"
  ) %>%
  mutate(
    TE_group = factor(TE_group, levels = simplified_order),
    divergence = (bin - 0.5) / 100,
    estimated_time_Myr =
      divergence / (2 * substitution_rate) / 1e6,
    Mbp = bp / 1e6
  )

# Confirm that every bin retains exactly the same total length.
original_totals <- landscape %>%
  group_by(bin) %>%
  summarise(original_bp = sum(bp), .groups = "drop")

simplified_totals <- simplified %>%
  group_by(bin) %>%
  summarise(simplified_bp = sum(bp), .groups = "drop")

check_totals <- full_join(
  original_totals,
  simplified_totals,
  by = "bin"
)

stopifnot(
  !anyNA(check_totals),
  all(check_totals$original_bp == check_totals$simplified_bp)
)

make_simplified_plot <- function(time_axis = FALSE) {
  x_variable <- if (time_axis) {
    "estimated_time_Myr"
  } else {
    "divergence"
  }

  bar_width <- if (time_axis) {
    time_bin_width * 0.9
  } else {
    0.009
  }

  x_maximum <- if (time_axis) {
    0.5 / (2 * substitution_rate) / 1e6
  } else {
    0.5
  }

  x_breaks <- if (time_axis) {
    seq(0, 30, 5)
  } else {
    seq(0, 0.5, 0.05)
  }

  ggplot(
    simplified,
    aes(
      x = .data[[x_variable]],
      y = Mbp,
      fill = TE_group
    )
  ) +
    geom_col(
      width = bar_width,
      position = position_stack(reverse = TRUE),
      colour = "white",
      linewidth = 0.10
    ) +
    scale_fill_manual(
      values = simplified_colours,
      limits = simplified_order,
      drop = FALSE
    ) +
    scale_x_continuous(
      breaks = x_breaks,
      limits = c(0, x_maximum),
      expand = expansion(mult = c(0.025, 0.02))
    ) +
    scale_y_continuous(
      limits = c(0, maximum_Mbp * 1.08),
      expand = expansion(mult = c(0.015, 0))
    ) +
    labs(
      title = if (time_axis) {
        "TE landscape — estimated divergence time"
      } else {
        "TE sequence divergence landscape — Altai_5"
      },
      x = if (time_axis) {
        "Estimated divergence time (Myr)"
      } else {
        "Sequence divergence (proportion)"
      },
      y = "Sequence (Mbp)",
      fill = "TE group"
    ) +
    legend_guide +
    common_theme
}

simplified_plots <- list(
  make_simplified_plot(FALSE),
  make_simplified_plot(TRUE)
)

simplified_stems <- c(
  "04_TE_divergence_simplified",
  "05_TE_estimated_divergence_time_simplified"
)

for (i in seq_along(simplified_plots)) {
  for (extension in c("pdf", "png")) {
    filename <- paste0(simplified_stems[i], ".", extension)
    destination <- file.path(plot_dir, filename)

    ggsave(
      filename = destination,
      plot = simplified_plots[[i]],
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
}

write_tsv(
  simplified,
  file.path(summary_dir, "TE_landscape_simplified_data.tsv")
)

message("Additional simplified figures saved.")
message("LINE and MITE categories combined; DNA categories retained.")