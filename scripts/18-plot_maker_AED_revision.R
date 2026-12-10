library(tidyverse)

# ============================================================================
# Settings
# Read existing cumulative AED data. Do not rerun MAKER.
# Only the explicitly named v2 outputs may be replaced.
# ============================================================================

workdir <- "/data/users/srais/genome_annotation_course"

input <- file.path(
  workdir,
  "output/MAKER/final/assembly.all.maker.renamed.gff.AED.txt"
)

plot_dir <- file.path(workdir, "plots/MAKER_quality")
summary_dir <- file.path(workdir, "summaries/annotation_quality")
summary_plot_dir <- file.path(summary_dir, "plots")

stems <- c(
  "03_MAKER_AED_cumulative_bars_revision_v2",
  "04_MAKER_AED_cumulative_curve_revision_v2"
)

table_path <- file.path(
  summary_dir,
  "MAKER_AED_cumulative_revision_v2.tsv"
)

stopifnot(file.exists(input))

# ============================================================================
# Read and validate the existing cumulative proportions
# ============================================================================

aed <- read_table(
  input,
  skip = 1,
  col_names = c("AED", "cumulative_fraction"),
  show_col_types = FALSE
) %>%
  arrange(AED)

stopifnot(
  nrow(aed) > 1,
  all(is.finite(aed$AED)),
  all(is.finite(aed$cumulative_fraction)),
  !anyDuplicated(aed$AED),
  all(aed$AED >= 0 & aed$AED <= 1),
  all(
    aed$cumulative_fraction >= 0 &
      aed$cumulative_fraction <= 1
  ),
  all(diff(aed$cumulative_fraction) >= -1e-8)
)

aed <- aed %>%
  mutate(
    cumulative_percent = 100 * cumulative_fraction,
    threshold_group = factor(
      if_else(
        AED <= 0.5,
        "AED threshold ≤ 0.5",
        "AED threshold > 0.5"
      ),
      levels = c(
        "AED threshold ≤ 0.5",
        "AED threshold > 0.5"
      )
    )
  )

threshold <- aed %>%
  filter(abs(AED - 0.5) < 1e-8)

stopifnot(nrow(threshold) == 1)

threshold_label <- sprintf(
  "Reference threshold: AED = 0.5\nCumulative percentage: %.1f%%",
  threshold$cumulative_percent
)

blue <- "#0072B2"
orange <- "#E69F00"
red <- "#D62728"

# ============================================================================
# Shared appearance: bold titles, black axes, no background grid
# ============================================================================

common_theme <- theme_classic(base_size = 14) +
  theme(
    plot.title = element_text(
      hjust = 0.5,
      face = "bold",
      size = 18,
      margin = margin(b = 15)
    ),
    axis.title = element_text(
      size = 14,
      face = "bold"
    ),
    axis.text = element_text(
      colour = "black",
      size = 12
    ),
    axis.line = element_line(
      colour = "black",
      linewidth = 0.6
    ),
    axis.ticks = element_line(
      colour = "black",
      linewidth = 0.6
    ),
    panel.grid = element_blank(),
    legend.position = "top",
    legend.title = element_blank(),
    legend.text = element_text(
      size = 13,
      face = "bold"
    ),
    legend.key.size = grid::unit(0.6, "cm"),
    plot.margin = margin(20, 25, 20, 20),
    plot.background = element_rect(
      fill = "white",
      colour = NA
    )
  )

# Add the same red reference marker to both figures.
add_threshold <- function(p) {
  p +
    geom_vline(
      xintercept = 0.5,
      linetype = "dashed",
      colour = red,
      linewidth = 1.2
    ) +
    annotate(
      "segment",
      x = 0.70,
      y = 65,
      xend = 0.505,
      yend = 65,
      colour = red,
      linewidth = 0.8,
      arrow = grid::arrow(
        length = grid::unit(0.18, "cm")
      )
    ) +
    annotate(
      "label",
      x = 0.60,
      y = 48,
      label = threshold_label,
      hjust = 0,
      size = 4.2,
      fontface = "bold",
      colour = red,
      fill = "white"
    )
}

# ============================================================================
# Figure 1: cumulative barplot
# ============================================================================

bar_width <- min(diff(aed$AED)) * 0.85

p_bars <- ggplot(
  aed,
  aes(
    x = AED,
    y = cumulative_percent,
    fill = threshold_group
  )
) +
  geom_col(
    width = bar_width,
    colour = "black",
    linewidth = 0.25
  ) +
  scale_fill_manual(
    values = c(
      "AED threshold ≤ 0.5" = blue,
      "AED threshold > 0.5" = orange
    ),
    drop = FALSE
  ) +
  scale_x_continuous(
    breaks = seq(0, 1, 0.1),
    expand = expansion(add = 0.025)
  ) +
  scale_y_continuous(
    breaks = seq(0, 100, 20),
    limits = c(0, 105),
    labels = function(x) paste0(x, "%"),
    expand = expansion(mult = c(0, 0))
  ) +
  labs(
    title = "Cumulative barplot of MAKER AED scores",
    x = "Annotation Edit Distance (AED)",
    y = "Cumulative percentage of models",
    caption = NULL
  ) +
  common_theme

p_bars <- add_threshold(p_bars)

# ============================================================================
# Figure 2: cumulative curve
# ============================================================================

p_curve <- ggplot(
  aed,
  aes(x = AED, y = cumulative_percent)
) +
  geom_line(
    colour = blue,
    linewidth = 1.2
  ) +
  geom_point(
    colour = blue,
    size = 1.6
  ) +
  scale_x_continuous(
    breaks = seq(0, 1, 0.1),
    expand = expansion(add = 0.025)
  ) +
  scale_y_continuous(
    breaks = seq(0, 100, 20),
    limits = c(0, 105),
    labels = function(x) paste0(x, "%"),
    expand = expansion(mult = c(0, 0))
  ) +
  labs(
    title = "Cumulative curve of MAKER AED scores",
    x = "Annotation Edit Distance (AED)",
    y = "Cumulative percentage of models",
    caption = NULL
  ) +
  common_theme

p_curve <- add_threshold(p_curve) +
  geom_point(
    data = threshold,
    colour = red,
    size = 3.5
  )

# ============================================================================
# Save the v2 figures: one landscape A4 page per PDF
# Earlier versions and input data are not modified.
# ============================================================================

dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(summary_plot_dir, recursive = TRUE, showWarnings = FALSE)

plots <- list(p_bars, p_curve)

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

write_tsv(
  aed %>%
    select(AED, cumulative_fraction, cumulative_percent),
  table_path
)

message("Both v2 figures updated without captions.")
message("Earlier figures and source data were not modified.")