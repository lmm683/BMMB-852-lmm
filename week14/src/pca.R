# Creates a PCA plot from a counts matrix and design CSV (defaulting to the
# Week 14 files when no input paths are supplied).
# Uses log2 CPM values from the 500 most variable genes, colors samples by group,
# and saves the plot as results/pca.png.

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
  stop("Usage: Rscript src/pca.R [counts_matrix.csv design.csv]")
}
results_dir <- file.path(project_dir, "results")
if (!dir.exists(results_dir) && !dir.create(results_dir, recursive = TRUE)) {
  stop("Could not create results directory: ", results_dir)
}
output_file <- file.path(results_dir, "pca.png")

counts <- read.csv(counts_file, check.names = FALSE, stringsAsFactors = FALSE)
design <- read.csv(design_file, check.names = FALSE, stringsAsFactors = FALSE)

if (!all(c("id", "name") %in% names(counts))) {
  stop("counts_matrix.csv must contain 'id' and 'name' columns.")
}
if (!all(c("sample", "group") %in% names(design))) {
  stop("design.csv must contain 'sample' and 'group' columns.")
}
if (nrow(design) < 3L || anyNA(design$sample) || anyNA(design$group) ||
    any(!nzchar(design$sample)) || any(!nzchar(design$group)) ||
    anyDuplicated(design$sample)) {
  stop("design.csv must contain at least three samples with unique names and non-empty groups.")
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

cpm <- sweep(count_matrix, 2L, library_sizes, "/") * 1e6
log_cpm <- log2(cpm + 1)
gene_variance <- apply(log_cpm, 1L, var)
variable_genes <- which(is.finite(gene_variance) & gene_variance > 0)
if (length(variable_genes) < 2L) {
  stop("At least two variable genes are required to calculate a PCA.")
}
top_genes <- variable_genes[
  order(gene_variance[variable_genes], decreasing = TRUE)
]
top_genes <- head(top_genes, 500L)

pca <- prcomp(t(log_cpm[top_genes, , drop = FALSE]), center = TRUE)
if (length(pca$sdev) < 2L) {
  stop("At least two principal components are required to make the plot.")
}
variance_explained <- pca$sdev^2 / sum(pca$sdev^2) * 100

groups <- unique(design$group)
group_colors <- setNames(grDevices::hcl.colors(length(groups), "Dark 3"), groups)
sample_colors <- unname(group_colors[design$group])
plot_limits <- function(values) {
  limits <- range(values)
  padding <- max(diff(limits) * 0.15, 0.5)
  limits + c(-padding, padding)
}

grDevices::png(output_file, width = 900, height = 700, res = 120)
# Axis labels show variance explained; point labels are sample names and colors indicate group.
plot(
  pca$x[, 1L],
  pca$x[, 2L],
  xlim = plot_limits(pca$x[, 1L]),
  ylim = plot_limits(pca$x[, 2L]),
  col = sample_colors,
  pch = 19,
  xlab = sprintf("PC1 (%.1f%%)", variance_explained[1L]),
  ylab = sprintf("PC2 (%.1f%%)", variance_explained[2L]),
  main = "PCA of gene counts"
)
text(
  pca$x[, 1L],
  pca$x[, 2L],
  labels = design$sample,
  pos = 3,
  cex = 0.8
)
legend(
  "topright",
  legend = groups,
  col = unname(group_colors[groups]),
  pch = 19,
  title = "Group"
)
grDevices::dev.off()

message("Wrote PCA plot to ", output_file)
