# Week 14 Assignment - Generate a PCA Plot and Heatmap

## Results

### PCA Plot

<img width="450" height="350" alt="image" src="https://github.com/user-attachments/assets/529742a9-04ee-4161-b661-f4033c95efe4" />


This PCA plot displays quite a strong separation along the PC1 axis, showing a large difference between the groups on that spectrum, but there is not much difference between the groups for the PC2 axis.

### Heatmap

<img width="450" height="375" alt="image" src="https://github.com/user-attachments/assets/b5801a47-56d3-4da5-bbc5-4f335d990440" />

The heatmap I generated from the data looks like it has decently strong trends, but most points only have a z-score of roughly 1 or -1, with only one point having a z-score of a little more than 2. While this does still suggest trends, and there isn't too much intermingling of colors, it shows that they arent starkly different. 

## Process

I started by getting my week14 directory set up with a Makefile and this README.md. Then, added a "download" command in the Makefile to curl the necessary csv files. From there, I worked with VS code's Copilot to build R scripts for generating a PCA plot and a heatmap of the data. There were a few things that the AI needed redirecting with, if it was pulling information from the wrong file, or if the generated plots were missing information, but after some back and forth I believe the results look appropriate. 

## Using the Makefile

Both R scripts can be run through the makefile, and the csv files are interchangeable through the makefile commands. Default files are the files used for this assignment. 

```bash
# Download inputs, then generate both plots in order.
make all

# For custom csv files, use a format as such:
make all COUNTS_FILE=my_counts.csv DESIGN_FILE=my_design.csv

# Download the count matrix and matching design file.
make download

# Generate a PCA plot from the configured input files.
make pca

# Generate a clustered heatmap from the configured input files.
make heatmap
```
