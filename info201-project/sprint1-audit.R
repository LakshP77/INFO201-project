# Sprint 1: inventory and quality checks only; raw files are unchanged.
files <- c("homeless_shelters.csv", "Unauthorized_Encampment_Reports_20261208.csv")
datasets <- setNames(lapply(files, function(f) {
  read.csv(file.path("data", f), check.names = FALSE, fileEncoding = "UTF-8-BOM",
           skip = if (f == "homeless_shelters.csv") 1 else 0,
           colClasses = "character", na.strings = c("", "NA"))
}), files)

for (filename in names(datasets)) {
  d <- datasets[[filename]]
  cat("\nDATASET:", filename, "\nRows:", nrow(d), "Columns:", ncol(d), "\n")
  # Count each NA once, alongside whitespace-only cells.
  missing <- vapply(d, function(x) sum(is.na(x) | (!is.na(x) & trimws(x) == "")), numeric(1))
  print(data.frame(Column = names(d), Missing = missing,
                   Percent = round(100 * missing / nrow(d), 2)), row.names = FALSE)
  cat("Exact duplicate rows beyond first occurrence:", sum(duplicated(d)), "\n")
  ids <- intersect(c("OBJECTID", "GLOBALID", "AMWO ID", "Bench ID",
                     "Service Request Number"), names(d))
  for (id in ids) {
    x <- d[[id]]
    x <- x[!is.na(x) & trimws(x) != ""]
    cat("Repeated nonmissing", id, "beyond first:", sum(duplicated(x)), "\n")
  }
  dates <- grep("date|^Year", names(d), ignore.case = TRUE, value = TRUE)
  for (field in dates) {
    x <- trimws(d[[field]])
    x <- x[!is.na(x) & x != ""]
    if (!length(x)) {
      cat("Date field", field, ": all missing\n")
    } else if (grepl("^Year", field)) {
      years <- suppressWarnings(as.integer(x))
      cat("Year field", field, ":", paste(range(years, na.rm = TRUE), collapse = " to "),
          "; invalid:", sum(is.na(years)), "\n")
    } else {
      parsed <- as.Date(x, format = "%m/%d/%Y")
      cat("Date field", field, ":", paste(range(parsed, na.rm = TRUE), collapse = " to "),
          "; unparsed:", sum(is.na(parsed)), "\n")
    }
  }
  for (field in intersect(c("Council District", "Status", "Jurisdiction", "Life Cycle Status Code (AMWO)"), names(d))) {
    cat("\nValues of", field, "\n")
    print(table(d[[field]], useNA = "ifany"))
  }
  for (field in intersect(c("x", "y", "Latitude (AMWO)", "Longitude (AMWO)", "Latitude", "Longitude", "X_Value", "Y_Value"), names(d))) {
    x <- suppressWarnings(as.numeric(d[[field]]))
    cat("Coordinate", field, ": valid", sum(!is.na(x)), "; zeros", sum(x == 0, na.rm = TRUE), "; range",
        if (all(is.na(x))) "unavailable" else paste(range(x, na.rm = TRUE), collapse = " to "), "\n")
  }
  if ("Bench ID" %in% names(d)) {
    cat("Repeated Bench ID values (counts):\n")
    counts <- table(d[["Bench ID"]])
    print(counts[counts > 1])
  }
  if ("Program Name" %in% names(d)) {
    cat("Repeated program names beyond first:", sum(duplicated(d[["Program Name"]])), "\n")
    cat("Project types:\n"); print(table(d[["Project Type"]], useNA = "ifany"))
    cat("Subregions:\n"); print(table(d[["Subregion"]], useNA = "ifany"))
  }
}
