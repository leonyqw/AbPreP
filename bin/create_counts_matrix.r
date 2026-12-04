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
    make_option("--input", type = "character", metavar="path", help = "Path to heavy and light chain files"),
    make_option("--nanobody", type = "logical", default = FALSE, help = "Run nanobody mode [default: false]")
)

opt <- parse_args(OptionParser(option_list = option_list))
cols_keep_path  <- opt$keep_cols
files_path  <- opt$input
nanobody_flag <- opt$nanobody

################################################
## CREATE COUNTS MATRIX                       ##
################################################

# Get list of column names to keep
columns_to_keep <- read_csv(cols_keep_path) |>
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
    file_data[, sample := sub(paste0("(-\\d+)?_annot_", chain, "\\.csv$"),
                          "", basename(file))]
    file_data
  }))

  # Set values as booleans
  full_table[, productive := as.logical(productive)]
  full_table[, complete_vdj := as.logical(complete_vdj)]
  
  # Keep only unique rows by sequence header (remove duplicates)
  unique(full_table, by = "sequence_header")
}

# Get list of columns to keep and drop
drop <- c("sequence_header", "productive_H", "productive_L",
          "complete_vdj_H", "complete_vdj_L")

# Read in heavy and light chain files
H_chains <- read_chain("heavy", files_path)

# If nanobody flag is false
if (!nanobody_flag) {
  
  # Read in light chains
  L_chains <- read_chain("light", files_path)

  # combine the H and L chains into one table
  counts_matrix <- merge(H_chains, L_chains,
                        by = "sequence_header",
                        all.x = TRUE,                 # keep every heavy chain
                        sort = FALSE,                 # skip sorting by sequence_header
                        suffixes = c("_H", "_L"))
  
  # Columns to keep
  keep_cols <- setdiff(names(counts_matrix), drop)
  
  # Create the per sequence clone table of only productive sequences
  counts_matrix <- counts_matrix[(productive_H & productive_L) &
                                   (cdr3_aa_H != cdr3_aa_L),
                                 ..keep_cols]
} else {
  # Create counts matrix
  counts_matrix <- H_chains
  cols <- setdiff(names(counts_matrix), "sequence_header")
  setnames(counts_matrix, cols, paste0(cols, "_H"))
  
  # Columns to keep
  keep_cols <- setdiff(names(counts_matrix), drop)
    
  # Create the per sequence clone table of only productive sequences
  counts_matrix <- counts_matrix[(productive_H), ..keep_cols]
}

# Update sample column name and order
setnames(counts_matrix, "sample_H", "sample", skip_absent = TRUE)
# Remove sample_L column if it exists
if ("sample_L" %in% names(counts_matrix)) counts_matrix[, sample_L := NULL]
setcolorder(counts_matrix, "sample")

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