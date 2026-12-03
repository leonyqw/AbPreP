#!/usr/bin/env Rscript

# Process the heavy (and light chain) outputs from riot ,and summarises counts per VH-VL clone pair.

################################################
## LOAD LIBRARIES                             ##
################################################

library(data.table)
library(dplyr)
library(optparse)
library(readr)

################################################
## PARSE COMMAND-LINE PARAMETERS              ##
################################################

option_list <- list(
    make_option("--keep_cols", type = "character", metavar="path", help = "Path to files for columns to keep"),
    make_option("--input", type = "character", metavar="path", help = "Path to heavy and light chain files")
)

opt <- parse_args(OptionParser(option_list = option_list))
cols_keep_path  <- opt$keep_cols
files_path  <- opt$input

################################################
## CREATE COUNTS MATRIX                       ##
################################################

# Get list of column names to keep
columns_to_keep_df <- read_csv(cols_keep_path)
columns_to_keep <- columns_to_keep_df |>
  filter(flag_keep) |>
  select(variable)

# Declare function to read in all files for a given chain (heavy or light)
read_chain <- function(chain, files_path) {
  files <- list.files(files_path, pattern = paste0("_", chain, "\\.csv$"), full.names = TRUE)
  
  # Create counts table
  full_table <- rbindlist(lapply(files, function(file) {
    
    # Read in each file as a table
    file_data <- fread(file, select = columns_to_keep, na.strings = c("", "NA"))
    
    # Get sample name as column
    file_data[, sample := sub(paste0("_annot_", chain, "\\.csv$"), "", basename(file))]
    file_data
  }))

  # Set values as booleans
  full_table[, productive := as.logical(productive)]
  full_table[, complete_vdj := as.logical(complete_vdj)]
  
  # Keep only unique rows by sequence header (remove duplicates)
  unique(full_table, by = "sequence_header")
}

# Read in heavy and light chain files
H_chains <- read_chain("heavy", files_path)
L_chains <- read_chain("light", files_path)

# combine the H and L chains into one table
counts_matrix <- merge(H_chains, L_chains,
                     by = "sequence_header",
                     all.x = TRUE,                 # keep every heavy chain
                     sort = FALSE,                 # skip sorting by sequence_header
                     suffixes = c("_H", "_L"))

# Update sample column name and order
setnames(counts_matrix, "sample_H", "sample")
counts_matrix[, sample_L := NULL]
setcolorder(counts_matrix, "sample")

# Get list of columns to keep and drop
drop <- c("sequence_header", "productive_H", "productive_L",
          "complete_vdj_H", "complete_vdj_L")
keep <- setdiff(names(counts_matrix), drop)

# Create the per sequence clone table of only productive sequences
counts_matrix <- counts_matrix[(productive_H & productive_L) &   # both chains productive
                              (cdr3_aa_H != cdr3_aa_L),         # HCDR3 and LCDR3 differ
                              ..keep]

# Get counts for each unique clone
counts_matrix <- counts_matrix[, .(count = .N), by = names(counts_matrix)]

# Write output
fwrite(counts_matrix, "counts_matrix.csv", na = "NA")

################################################
## R SESSION INFO                             ##
################################################

RLogFile <- "R_sessionInfo.log"

sink(RLogFile)
a <- sessionInfo()
print(a)
sink()

################################################
################################################