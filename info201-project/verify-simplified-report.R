# Development checks only. Run from the project directory after editing report.qmd.
# Nothing in this file is sourced by the report.
raw_paths <- c("data/homeless_shelters.csv",
               "data/Unauthorized_Encampment_Reports_20261208.csv")
raw_before <- tools::md5sum(raw_paths)
code_path <- tempfile(fileext = ".R")
knitr::purl("report.qmd", output = code_path, quiet = TRUE)
analysis <- new.env()
source(code_path, local = analysis, echo = FALSE)
unlink(code_path)

old_counts <- readr::read_csv("data/processed/sprint2/zip-comparison.csv",
  col_types = readr::cols(zip = readr::col_character()), show_col_types = FALSE)
old_counts <- dplyr::arrange(old_counts, zip)
new_counts <- dplyr::arrange(analysis$zip_counts, zip)
stopifnot(identical(old_counts$zip, new_counts$zip),
  all(old_counts$listed_emergency_shelter_programs == new_counts$programs),
  all(old_counts$retained_requests_2025 == new_counts$requests),
  !anyDuplicated(new_counts$zip))

old_requests <- readr::read_csv("data/processed/sprint2/requests-2025-filtered.csv",
  col_types = readr::cols(.default = readr::col_character()), show_col_types = FALSE)
stopifnot(setequal(old_requests$`Service Request Number`,
                  analysis$requests$`Service Request Number`),
  nrow(old_requests) == nrow(analysis$requests),
  !anyDuplicated(analysis$requests$`Service Request Number`),
  length(unique(format(analysis$requests$date, "%m"))) == 12)

old_shelters <- readr::read_csv("data/processed/sprint2/shelters-filtered.csv",
  col_types = readr::cols(.default = readr::col_character()), show_col_types = FALSE)
old_keys <- paste(stringr::str_squish(old_shelters$`Program Name`),
  stringr::str_squish(old_shelters$Agency), stringr::str_squish(old_shelters$Address))
new_keys <- paste(stringr::str_squish(analysis$shelters$`Program Name`),
  stringr::str_squish(analysis$shelters$Agency), stringr::str_squish(analysis$shelters$Address))
stopifnot(setequal(old_keys, new_keys), length(old_keys) == length(new_keys))

old_groups <- readr::read_csv("data/processed/sprint3/group-distributions.csv",
  show_col_types = FALSE) %>% dplyr::arrange(zip_count)
new_groups <- dplyr::arrange(analysis$group_comparison, zip_codes)
stopifnot(all(new_groups$zip_codes == old_groups$zip_count),
  all(new_groups$median_requests == old_groups$median_requests_per_zip),
  identical(raw_before, tools::md5sum(raw_paths)))

request_built <- ggplot2::ggplot_build(analysis$request_plot)$data[[1]]
program_built <- ggplot2::ggplot_build(analysis$program_plot)$data[[1]]
scatter_built <- ggplot2::ggplot_build(analysis$relationship_plot)$data[[1]]
stopifnot(nrow(request_built) == nrow(new_counts),
  nrow(program_built) == nrow(new_counts), nrow(scatter_built) == nrow(new_counts),
  identical(request_built$y, program_built$y),
  sum(program_built$x == 0) == sum(new_counts$programs == 0),
  all(scatter_built$x == analysis$zip_counts$programs),
  all(scatter_built$y == analysis$zip_counts$requests))

summary <- c(
  sprintf("PASS: %s listed programs, %s retained requests, %s unique ZIPs",
    sum(new_counts$programs), sum(new_counts$requests), nrow(new_counts)),
  "PASS: Every ZIP count matches the previously verified comparison",
  "PASS: Same retained request IDs and shelter name/agency/address records",
  "PASS: Group sizes and medians match Sprint 3; all 12 months have requests",
  "PASS: Each chart retains every ZIP; bar ZIP ordering matches; zeros retained",
  "PASS: Scatter coordinates match the computed counts; raw file hashes unchanged"
)
writeLines(summary, "simplified-report-verification.txt")
cat(paste(summary, collapse = "\n"), "\n")
