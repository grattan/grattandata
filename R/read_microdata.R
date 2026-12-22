#' @title read_microdata loads data from the Grattan Institute data warehouse
#'
#' @description \code{read_microdata()} loads data from the Grattan Institute
#' data warehouse. This function finds the file you're looking for with
#' \code{find_filename()} and imports it using \code{rio::import()}.
#' Run \code{browseVignettes("grattandata")} for  more on how to use
#' \code{read_microdata()}.
#'
#' This function requires access to the Grattan Institute data warehouse, which
#' is a SharePoint library synced to your computer with OneDrive. If you do not
#' have access to it the function will not work. Run
#' \code{check_warehouse_access()} if you are unsure if you have access. Files
#' that are only stored online in OneDrive are downloaded before they're
#' imported, which may take time.
#'
#' @param filename A filename, or fragment of a filename, corresponding to
#' a file in the Grattan data warehouse, such as "SIH15BP.dta".
#' Can include, or not include, the directory name(s). If you specify a
#' file extension, such as ".dta", ".csv", or ".sas7bdat", the extension
#' must match exactly. See examples below for more information.
#'
#' @param fast `FALSE` by default. If set to `TRUE`, `read_microdata()` will
#' look for a ".fst" or ".parquet" version of the file you have requested, and load it if
#' it exists. If both exist, .fst will be preferred. Fast files are compressed data formats 
#' that are quick to load. Note that fast files do not include attributes such as column 
#' labels that may be present in Stata and SAS files.
#'
#' @param catalog_file Optional. Filename of SAS catalogue file,
#' including extension. For use with SAS files that store labels in a
#' separate catalogue file. Must be located in the same directory as the data,
#' or a subdirectory of that directory. Will be ignored if `fast` is `TRUE`.
#'
#' @param setclass Optional. A character vector specifying the format of the
#' object you wish to import. Default is "tbl", a tibble. Other options are
#' "data.table" and "data.frame". See `?rio::import`.
#' 
#' @param write_fast `FALSE` by default. Set to "fst" or "parquet" to save a
#' fast-loading copy of the file you've requested in that format, in an "fst"
#' or "parquet" folder next to it, if one doesn't already exist. This needs
#' permission to edit the data warehouse, so is usually only done by the
#' people who manage it. No copy is made of a file that's already a ".fst"
#' or ".parquet" file.
#'
#' @param write_fst Deprecated. Use `write_fast` instead.
#'
#' @param ... arguments passed to `rio::import()`. See `?rio::import`
#'
#' @details
#' `read_microdata()` uses the `find_filename()` function to search the Grattan
#' data warehouse for a file that matches the filename you supply.
#' If no matches are found, it will return an error. If one match is found,
#' it will load the file. If more than one files are found that match your
#' filename, it will tell you what the matches are so you can be more specific.
#'
#' `read_microdata()` loads files using `rio::import()`. See `?rio::import`
#' for information on the range of options you can specify, such as the number
#' of lines to skip in a CSV or the range and/or worksheet to import from an
#' Excel workbook.
#'
#' @examples
#'
#' # You can import a file by specifying its filename, without the path:
#' \dontrun{
#' sih_1516 <- read_microdata("SIH15bp.dta")
#' }
#'
#' # You can also include part of the file path if you like:
#' \dontrun{
#' sih_1516 <- read_microdata("abs/sih/2015-16/stata/SIH15BP.dta")
#' }
#'
#' # If the filename you supply matches multiple files in the data
#' # warehouse, you'll be told what the matches are so you can be
#' # more specific.
#' \dontrun{
#' sih_1516 <- read_microdata("SIH15BP")
#' }
#'
#'
#' @importFrom rio import
#' @importFrom fst write_fst
#' @importFrom arrow write_parquet read_parquet
#'
#' @name read_microdata
#' @export

read_microdata <- function(filename,
                           fast = FALSE,
                           catalog_file = NULL,
                           setclass = "tbl",
                           write_fast = FALSE,
                           write_fst = NULL,
                           ...) {
  if (!is.character(filename)) {
    stop("`filename` must be a character string.")
  }

  if (length(filename) != 1) {
    stop(paste0(
      "`filename` has ", length(filename), " elements. ",
      "It must only have one."
    ))
  }

  if (isTRUE(fast) & !is.null(catalog_file)) {
    warning("`fast` is set to `TRUE`, so `catalog_file` will be ignored.")
    catalog_file <- NULL
  }

  if (!is.null(write_fst)) {
    warning("`write_fst` is deprecated. Use `write_fast = \"fst\"` instead.",
            call. = FALSE)
    write_fast <- if (isTRUE(write_fst)) "fst" else FALSE
  }

  if (!isFALSE(write_fast) &&
      !(length(write_fast) == 1 && write_fast %in% c("fst", "parquet"))) {
    stop("`write_fast` must be FALSE, \"fst\" or \"parquet\".", call. = FALSE)
  }

  path <- find_filename(filename)
  source_path <- path
  fst_present <- fst_exists(path)
  parquet_present <- parquet_exists(path)

  if (isTRUE(fast)) {
    if (isTRUE(fst_present)) {
      path <- construct_fst_path(path)
    } else if (isTRUE(parquet_present)) {
      path <- construct_parquet_path(path)
    }
  }

  # Construct catalog_file path if needed -----

  if (!is.null(catalog_file)) {
    files_in_dir <- list.files(dirname(path), recursive = TRUE)

    matched_catalog_file <- files_in_dir[grepl(catalog_file,
                                               files_in_dir,
                                               ignore.case = TRUE)]

    matched_catalog_file <- file.path(dirname(path), matched_catalog_file)

    if (length(matched_catalog_file) != 1) {
      stop(paste0(
        "Found ", length(matched_catalog_file), " matches for ",
        catalog_file, " in ", dirname(path)
      ))
    }
  } else { # Case where user did not specify catalog_file
    matched_catalog_file <- NULL
  }

  # Import file ------
  message(paste0(
    "Importing: ",
    path
  ))

  # Note: when passing null args (like `matched_catalog_file = NULL`)
  # to haven::read_dta, a warning is thrown.
  # We want to avoid that, so don't pass arg when user hasn't supplied it

  if (tolower(tools::file_ext(path)) == "parquet") {
    # rio reads parquet with nanoparquet; arrow is used here instead, as it's
    # already needed to write parquet files and handles large files well
    .file <- read_parquet_file(path, setclass = setclass, ...)
  } else if (is.null(matched_catalog_file)) {
    .file <- rio::import(
      file = path,
      setclass = setclass,
      ...
    )
  } else {
    .file <- rio::import(
      file = path,
      catalog_file = matched_catalog_file,
      setclass = setclass,
      ...
    )
  }

  # Save a fast-loading copy if asked to and there isn't one in that format.
  # A file that's already a fast-loading copy is never copied again.
  is_fast_file <- tolower(tools::file_ext(source_path)) %in% c("fst", "parquet")

  if (!isFALSE(write_fast) && !is_fast_file) {
    copy_present <- if (write_fast == "fst") fst_present else parquet_present
    has_write_access <- file.access(dirname(source_path), 2) == 0

    if (!copy_present && isTRUE(has_write_access)) {
      tryCatch(
        if (write_fast == "fst") {
          write_fst_file(file = .file, path = source_path)
        } else {
          write_parquet_file(file = .file, path = source_path)
        },
        error = function(e) {
          warning("Could not save a fast-loading copy of ", source_path,
                  ": ", conditionMessage(e), call. = FALSE)
        }
      )
    }
  }

  return(.file)
}
