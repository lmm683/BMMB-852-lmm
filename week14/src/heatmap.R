# Creates a clustered gene-expression heatmap from a counts matrix and design CSV
# (defaulting to the Week 14 files when no input paths are supplied).
# Shows the 50 most variable genes as row Z-scores, annotates sample groups, and
# saves the heatmap with a Z-score key as results/heatmap.png.

script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Could not determine the script location.")
}

script_dir <- dirname(normalizePath(sub("^--file=", "", script_arg)))
project_dir <- dirname(script_dir)
input_files <- commandArgs(trailingOnly = TRUE)
if (length(input_files) == 0L) {
  counts_file <- file.path(project_dir, "counts_matrix.csv")
  design_file <- file.path(project_dir, "design.csv")
} else if (length(input_files) == 2L) {
  counts_file <- input_files[[1L]]
  design_file <- input_files[[2L]]
} else {
  stop("Usage: Rscript src/heatmap.R [counts_matrix.csv design.csv]")
}
results_dir <- file.path(project_dir, "results")
if (!dir.exists(results_dir) && !dir.create(results_dir, recursive = TRUE)) {
  stop("Could not create results directory: ", results_dir)
}
output_file <- file.path(results_dir, "heatmap.png")

counts <- read.csv(counts_file, check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv(design_file, check.names = FALSE, stringsAsFactors = FALSE)

if (!all(c("id", "name") %in% names(counts))) {
  stop("counts_matrix.csv must contain 'id' and 'name' columns.")
}
if (!all(c("sample", "group") %in% names(design))) {
  stop("design.csv must contain 'sample' and 'group' columns.")
}
if (nrow(design) < 2L || anyNA(design$sample) || anyNA(design$group) ||
    any(!nzchar(design$sample)) || any(!nzchar(design$group)) ||
    anyDuplicated(design$sample)) {
  stop("design.csv must contain at least two samples with unique names and non-empty groups.")
}
if (anyDuplicated(names(counts))) {
  stop("counts_matrix.csv must have unique column names.")
}
if (!all(design$sample %in% names(counts))) {
  missing_samples <- setdiff(design$sample, names(counts))
  stop(
    "No matching count columns for design samples: ",
    paste(missing_samples, collapse = ", "),
    ". Run 'make download' to fetch the matching Week 14 files."
  )
}

count_data <- counts[, design$sample, drop = FALSE]
if (!all(vapply(count_data, is.numeric, logical(1)))) {
  stop("All sample columns in counts_matrix.csv must contain numeric counts.")
}
count_matrix <- as.matrix(count_data)
if (anyNA(count_matrix) || any(!is.finite(count_matrix)) || any(count_matrix < 0)) {
  stop("Counts must be finite, non-negative numbers.")
}

library_sizes <- colSums(count_matrix)
if (any(library_sizes == 0)) {
  stop("Every sample must have a non-zero library size.")
}

log_cpm <- log2(sweep(count_matrix, 2L, library_sizes, "/") * 1e6 + 1)
gene_variance <- apply(log_cpm, 1L, var)
variable_genes <- which(is.finite(gene_variance) & gene_variance > 0)
if (length(variable_genes) < 2L) {
  stop("At least two variable genes are required to make a heatmap.")
}
top_genes <- variable_genes[
  order(gene_variance[variable_genes], decreasing = TRUE)
]
top_genes <- head(top_genes, 50L)

heatmap_matrix <- log_cpm[top_genes, , drop = FALSE]
gene_sd <- apply(heatmap_matrix, 1L, sd)
heatmap_matrix <- sweep(
  sweep(heatmap_matrix, 1L, rowMeans(heatmap_matrix), "-"),
  1L,
  gene_sd,
  "/"
)
heatmap_matrix <- pmax(pmin(heatmap_matrix, 2.5), -2.5)

# Rows use gene names (falling back to IDs); unique labels distinguish repeated names.
gene_labels <- counts$name[top_genes]
missing_labels <- is.na(gene_labels) | !nzchar(gene_labels)
gene_labels[missing_labels] <- counts$id[top_genes][missing_labels]
rownames(heatmap_matrix) <- make.unique(gene_labels)

groups <- unique(design$group)
if ("color" %in% names(design)) {
  group_colors <- vapply(groups, function(group) {
    colors <- unique(design$color[design$group == group])
    if (anyNA(colors) || any(!nzchar(colors)) || length(colors) != 1L) {
      stop("Each group must have exactly one non-empty color in design.csv.")
    }
    colors[[1L]]
  }, character(1))
  invisible(grDevices::col2rgb(group_colors))
} else {
  group_colors <- setNames(grDevices::hcl.colors(length(groups), "Dark 3"), groups)
}
names(group_colors) <- groups
sample_colors <- unname(group_colors[design$group])

heatmap_colors <- grDevices::colorRampPalette(
  c("#2166AC", "#F7F7F7", "#B2182B")
)(101L)
heatmap_breaks <- seq(-2.5, 2.5, length.out = length(heatmap_colors) + 1L)
group_key <- paste(
  paste0(groups, " (", unname(group_colors[groups]), ")"),
  collapse = "   |   "
)

grDevices::png(output_file, width = 1800, height = 1500, res = 150)
op <- graphics::par(oma = c(0, 0, 4, 0))
# Columns are sample names; the top strip maps each sample to its design group.
stats::heatmap(
  heatmap_matrix,
  Rowv = TRUE,
  Colv = TRUE,
  scale = "none",
  col = heatmap_colors,
  breaks = heatmap_breaks,
  ColSideColors = sample_colors,
  labRow = rownames(heatmap_matrix),
  labCol = design$sample,
  margins = c(8, 10),
  cexRow = 0.65,
  cexCol = 1,
  main = "Top variable genes (row Z-scores of log2 CPM)"
)
graphics::mtext(
  paste("Sample group strip:", group_key),
  side = 3,
  outer = TRUE,
  line = 1.5,
  cex = 0.85
)
# The heatmap uses row Z-scores; values outside +/-2.5 are clipped to the key endpoints.
graphics::par(
  fig = c(0.85, 0.98, 0.25, 0.7),
  new = TRUE,
  mar = c(2, 0.5, 2, 3.5)
)
graphics::plot.new()
graphics::plot.window(
  xlim = c(0, 1),
  ylim = range(heatmap_breaks),
  xaxs = "i",
  yaxs = "i"
)
graphics::rect(
  xleft = 0,
  ybottom = head(heatmap_breaks, -1L),
  xright = 1,
  ytop = tail(heatmap_breaks, -1L),
  col = heatmap_colors,
  border = NA
)
graphics::axis(
  4,
  at = c(-2.5, -2, -1, 0, 1, 2, 2.5),
  las = 1,
  cex.axis = 0.8
)
graphics::mtext("Z-score", side = 3, line = 0.8, cex = 0.9)
graphics::box()
graphics::par(op)
grDevices::dev.off()

message("Wrote heatmap to ", output_file)
