.PHONY: all download pca heatmap

COUNTS_FILE ?= counts_matrix.csv
DESIGN_FILE ?= design.csv

# Download inputs, then generate both plots in order.
all: download
	Rscript src/pca.R "$(COUNTS_FILE)" "$(DESIGN_FILE)"
	Rscript src/heatmap.R "$(COUNTS_FILE)" "$(DESIGN_FILE)"

# Download the count matrix and matching design file.
download:
	curl -fsSL https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv -o "$(COUNTS_FILE)"
	curl -fsSL https://data.biostarhandbook.com/data/design.mrsa.2026.csv -o "$(DESIGN_FILE)"

# Generate a PCA plot from the configured input files.
pca:
	Rscript src/pca.R "$(COUNTS_FILE)" "$(DESIGN_FILE)"

# Generate a clustered heatmap from the configured input files.
heatmap:
	Rscript src/heatmap.R "$(COUNTS_FILE)" "$(DESIGN_FILE)"