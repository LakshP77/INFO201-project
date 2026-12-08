# Run from info201-project: Rscript prepare-sprint2.R
# Sprint 2 preparation only. No changes to raw CSVs; no graphs or conclusions.
library(readr)
library(dplyr)
library(stringr)
library(tidyr)

out <- "data/processed/sprint2"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
inputs <- c("data/homeless_shelters.csv",
            "data/Unauthorized_Encampment_Reports_20261208.csv",
            "sprint1-audit.R", "report.qmd", "report.html")
before <- tools::md5sum(inputs)

# Fixed, shared ZIP study scope. See analysis-plan.md for mapped sources and
# boundary limitations. This is a ZIP study area, not a point-in-city GIS test.
# Peripheral postal Seattle areas such as 98155 and 98168 are not assumed in-scope.
seattle_zips <- tibble(zip = c(
  "98101", "98102", "98103", "98104", "98105", "98106", "98107",
  "98108", "98109", "98112", "98115", "98116", "98117", "98118",
  "98119", "98121", "98122", "98125", "98126", "98133", "98134",
  "98136", "98144", "98146", "98177", "98178", "98195", "98199"
))
write_csv(seattle_zips, file.path(out, "seattle-zip-scope.csv"))

# Text import preserves ZIPs, identifiers and original field values.
# Shelter file has a one-line preamble above its header.
shelters_raw <- read_csv("data/homeless_shelters.csv", skip = 1,
  col_types = cols(.default = col_character()), trim_ws = FALSE,
  show_col_types = FALSE)
requests_raw <- read_csv("data/Unauthorized_Encampment_Reports_20261208.csv",
  col_types = cols(.default = col_character()), trim_ws = FALSE,
  show_col_types = FALSE)
stopifnot(nrow(problems(shelters_raw)) == 0, nrow(problems(requests_raw)) == 0)

project_types <- shelters_raw %>% count(`Project Type`, name = "rows")
write_csv(project_types, file.path(out, "shelter-project-types.csv"))

# A terminal Seattle, WA ZIP address establishes the directory's stated city.
# We accept city + ZIP without a street: sufficient at ZIP resolution, not proof
# of a physical shelter site. Subregion must agree to avoid contradictory locations.
# Count ZIP-shaped tokens only after WA: a five-digit street number is not a ZIP.
# ZIP+4 is accepted only when there is one unambiguous base ZIP.
shelters <- shelters_raw %>%
  mutate(
    source_row = row_number(),
    project_type = str_squish(`Project Type`),
    address_clean = str_squish(Address),
    state_zip_part = str_extract(address_clean, regex("\\bWA\\b.*$", ignore_case = TRUE)),
    zip_candidates = str_count(state_zip_part, "(?<![0-9])[0-9]{5}(?![0-9])"),
    zip = str_match(state_zip_part, "^WA\\s+([0-9]{5})(?:-[0-9]{4})?$" )[, 2],
    stated_seattle = coalesce(str_detect(address_clean,
      regex("(?:^|,\\s*)Seattle,\\s*WA\\b", ignore_case = TRUE)), FALSE),
    consistent_region = coalesce(str_squish(Subregion) == "Seattle Metro", FALSE),
    usable_zip = !is.na(zip) & coalesce(zip_candidates == 1, FALSE),
    exclusion_reason = case_when(
      is.na(project_type) | project_type != "Emergency Shelter" ~ "Not explicitly Emergency Shelter",
      !stated_seattle | !consistent_region ~ "Not explicit consistent Seattle location",
      !usable_zip ~ "Missing or ambiguous five-digit address ZIP",
      !zip %in% seattle_zips$zip ~ "ZIP outside verified study scope",
      TRUE ~ "Retained"
    )
  )

# Review exact names across the whole directory, not only retained entries.
repeated_names <- shelters %>%
  mutate(name_key = str_to_lower(str_squish(`Program Name`))) %>%
  add_count(name_key, name = "same_name_rows") %>%
  filter(same_name_rows > 1) %>%
  mutate(review_decision = case_when(
    name_key == "shell" ~ "Different agencies/cities: distinct listings; only Seattle entry eligible",
    name_key == "safe parking" ~ "Different agencies/addresses; all excluded as Safe Parking",
    TRUE ~ "Review required"
  ))
write_csv(repeated_names, file.path(out, "repeated-program-name-review.csv"))

# Same agency and address can contain separate named/funded programs. Review
# these candidates but do not deduplicate by location or by name alone.
same_site_review <- shelters %>%
  filter(project_type == "Emergency Shelter") %>%
  group_by(Agency, address_clean) %>%
  filter(n() > 1) %>% ungroup() %>%
  mutate(review_decision = "Retain distinct named listings; same site is not proof of same program; ask Gio")
write_csv(same_site_review, file.path(out, "same-site-program-review.csv"))

# No exact duplicate source rows were found. Stop if this changes so that a new
# file cannot silently change the reviewed deduplication decision.
stopifnot(sum(duplicated(shelters_raw)) == 0,
          !any(repeated_names$review_decision == "Review required"))
shelters_filtered <- shelters %>% filter(exclusion_reason == "Retained")
stopifnot(!anyDuplicated(str_to_lower(str_squish(shelters_filtered$`Program Name`))))
shelter_summary <- shelters_filtered %>%
  group_by(zip) %>% summarize(listed_emergency_shelter_programs = n(), .groups = "drop")

# Parse full timestamp explicitly as US month/day/year and 12-hour time.
# UTC is only a parsing convention; filter by the source's stated calendar date.
requests <- requests_raw %>%
  mutate(
    source_row = row_number(),
    created_timestamp = as.POSIXct(str_trim(`Created Date`),
      format = "%m/%d/%Y %I:%M:%S %p", tz = "UTC"),
    created_date = as.Date(created_timestamp, tz = "UTC"),
    zip = str_trim(`ZIP Code`),
    status_clean = str_squish(Status),
    exclusion_reason = case_when(
      is.na(created_date) ~ "Missing or unparseable Created Date",
      created_date < as.Date("2025-01-01") | created_date > as.Date("2025-12-31") ~ "Outside calendar year 2025",
      status_clean %in% c("Duplicate (Closed)", "Closed as Duplicate") ~ "Explicit duplicate status",
      is.na(zip) | !str_detect(zip, "^[0-9]{5}$") ~ "Missing or invalid five-digit ZIP",
      !zip %in% seattle_zips$zip ~ "ZIP outside verified study scope",
      TRUE ~ "Retained"
    )
  )
requests_filtered <- requests %>% filter(exclusion_reason == "Retained")
request_summary <- requests_filtered %>%
  group_by(zip) %>% summarize(retained_requests_2025 = n(), .groups = "drop")

# Sequential attrition: each excluded row has one first-failing reason.
shelter_steps <- tibble(reason = c("Not explicitly Emergency Shelter",
  "Not explicit consistent Seattle location", "Missing or ambiguous five-digit address ZIP",
  "ZIP outside verified study scope", "Confirmed duplicate program removed"))
request_steps <- tibble(reason = c("Missing or unparseable Created Date",
  "Outside calendar year 2025", "Explicit duplicate status",
  "Missing or invalid five-digit ZIP", "ZIP outside verified study scope"))
attrition <- function(data, steps, label) {
  counts <- data %>% count(exclusion_reason, name = "excluded")
  steps %>% left_join(counts, by = c("reason" = "exclusion_reason")) %>%
    mutate(dataset = label, step = row_number(), excluded = replace_na(excluded, 0L),
      retained = nrow(data) - cumsum(excluded), entering = retained + excluded) %>%
    select(dataset, step, reason, entering, excluded, retained)
}
filter_counts <- bind_rows(attrition(shelters, shelter_steps, "Shelters"),
                          attrition(requests, request_steps, "Requests"))

# Check months before and after the duplicate/ZIP exclusions.
months_2025 <- tibble(month = sprintf("2025-%02d", 1:12))
raw_months <- requests %>% filter(!is.na(created_date),
  created_date >= as.Date("2025-01-01"), created_date <= as.Date("2025-12-31")) %>%
  mutate(month = format(created_date, "%Y-%m")) %>% count(month, name = "before_status_zip_filters")
filtered_months <- requests_filtered %>% mutate(month = format(created_date, "%Y-%m")) %>%
  count(month, name = "retained_requests")
month_coverage <- months_2025 %>% left_join(raw_months, by = "month") %>%
  left_join(filtered_months, by = "month") %>%
  mutate(across(c(before_status_zip_filters, retained_requests), ~replace_na(.x, 0L)))

# Full join retains ZIPs on either side; joining raw rows would multiply counts.
# These zeros describe this filtered directory / request extract only.
comparison <- full_join(shelter_summary, request_summary, by = "zip", relationship = "one-to-one") %>%
  mutate(zip_presence = case_when(
    is.na(listed_emergency_shelter_programs) ~ "Requests only",
    is.na(retained_requests_2025) ~ "Shelters only",
    TRUE ~ "Both"
  ),
  listed_emergency_shelter_programs = replace_na(listed_emergency_shelter_programs, 0L),
  retained_requests_2025 = replace_na(retained_requests_2025, 0L),
  shelter_zero_meaning = if_else(listed_emergency_shelter_programs == 0,
    "Zero listed emergency shelter programs in filtered directory; not proof none exist", NA_character_)) %>%
  arrange(zip)
unmatched <- comparison %>% filter(zip_presence != "Both")

# Reconcile totals and every ZIP against the filtered records independently.
stopifnot(
  sum(shelter_summary$listed_emergency_shelter_programs) == nrow(shelters_filtered),
  sum(request_summary$retained_requests_2025) == nrow(requests_filtered),
  sum(comparison$listed_emergency_shelter_programs) == nrow(shelters_filtered),
  sum(comparison$retained_requests_2025) == nrow(requests_filtered),
  !anyDuplicated(comparison$zip), all(comparison$zip %in% seattle_zips$zip),
  all(month_coverage$retained_requests > 0),
  !anyDuplicated(requests_filtered$`Service Request Number`),
  sum(filter_counts$excluded[filter_counts$dataset == "Shelters"]) + nrow(shelters_filtered) == nrow(shelters),
  sum(filter_counts$excluded[filter_counts$dataset == "Requests"]) + nrow(requests_filtered) == nrow(requests)
)
for (i in seq_len(nrow(comparison))) {
  stopifnot(comparison$listed_emergency_shelter_programs[i] == sum(shelters_filtered$zip == comparison$zip[i]),
            comparison$retained_requests_2025[i] == sum(requests_filtered$zip == comparison$zip[i]))
}

write_csv(shelters_filtered, file.path(out, "shelters-filtered.csv"))
write_csv(requests_filtered, file.path(out, "requests-2025-filtered.csv"))
write_csv(shelter_summary, file.path(out, "shelter-counts-by-zip.csv"))
write_csv(request_summary, file.path(out, "request-counts-by-zip.csv"))
write_csv(comparison, file.path(out, "zip-comparison.csv"))
write_csv(unmatched, file.path(out, "unmatched-zips.csv"))
write_csv(filter_counts, file.path(out, "filtering-counts.csv"))
write_csv(month_coverage, file.path(out, "monthly-coverage-2025.csv"))

# Keep a compact row-level disposition for ALL records, including exclusions.
# source_row is 1-based within data rows (CSV record order), not physical line.
write_csv(shelters %>% select(source_row, `Program Name`, Agency, `Project Type`,
  Address, Subregion, zip, exclusion_reason), file.path(out, "shelter-row-dispositions.csv"))
write_csv(requests %>% select(source_row, `Service Request Number`, `Created Date`,
  created_date, Status, `ZIP Code`, zip, exclusion_reason), file.path(out, "request-row-dispositions.csv"))
write_csv(bind_rows(shelters %>% count(exclusion_reason) %>% mutate(dataset = "Shelters"),
  requests %>% count(exclusion_reason) %>% mutate(dataset = "Requests")),
  file.path(out, "disposition-totals.csv"))
after <- tools::md5sum(inputs)
stopifnot(identical(before, after))
write_csv(tibble(file = names(before), md5_before = unname(before), md5_after = unname(after)),
  file.path(out, "input-integrity.csv"))

# Verify CSV round trips using explicit text ZIP types.
saved <- read_csv(file.path(out, "zip-comparison.csv"),
  col_types = cols(zip = col_character()), show_col_types = FALSE)
stopifnot(identical(saved$zip, comparison$zip),
  all(saved$listed_emergency_shelter_programs == comparison$listed_emergency_shelter_programs),
  all(saved$retained_requests_2025 == comparison$retained_requests_2025))
capture.output(sessionInfo(), file = file.path(out, "session-info.txt"))
writeLines(c("PASS: source and Sprint 1 file hashes unchanged",
  "PASS: import parsing; unique retained request IDs; one row per joined ZIP",
  "PASS: all 12 months retain records; counts reconcile at every ZIP and overall",
  "PASS: all raw rows accounted for by retained + excluded; saved ZIPs are text"),
  file.path(out, "verification.txt"))
print(filter_counts, n = Inf, width = Inf)
print(month_coverage, n = Inf)
print(comparison, n = Inf, width = Inf)
cat("Preparation checks passed. Outputs:", out, "\n")
