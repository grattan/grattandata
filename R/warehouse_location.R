#' @title Find the Grattan data warehouse on your computer
#'
#' @description The Grattan data warehouse is a SharePoint library that is
#' synced to your computer with OneDrive. \code{get_warehouse_location()}
#' returns the path to the warehouse's \code{Microdata} folder on this
#' computer.
#'
#' @details The warehouse is found by looking in the folders that OneDrive
#' syncs to (\code{~/Library/CloudStorage} on a Mac; the folders listed in
#' the Windows registry by OneDrive, and those in your user folder, on a PC)
#' for a \code{Microdata} folder that contains the warehouse's
#' \code{_DO NOT DELETE THIS FOLDER_} file. It's found whether you sync the
#' whole library or just its \code{Microdata} folder.
#'
#' If the warehouse is synced somewhere unusual, set the
#' \code{R_GRATTANDATA_WAREHOUSE} environment variable to the path of the
#' \code{Microdata} folder, for example in your \code{.Renviron} file
#' (run \code{usethis::edit_r_environ()} to open it).
#'
#' @return The path to the warehouse's \code{Microdata} folder, as a string.
#' An error is given if the warehouse can't be found.
#'
#' @examples
#' \dontrun{
#' get_warehouse_location()
#' }
#'
#' @export

get_warehouse_location <- function() {
  path <- find_warehouse()

  if (is.na(path)) {
    stop(warehouse_not_found_message(), call. = FALSE)
  }

  path
}

#' @title Check that you can access the Grattan data warehouse
#'
#' @description Use of \code{read_microdata()} relies on access to the
#' Grattan data warehouse, which is a SharePoint library synced to your
#' computer with OneDrive. \code{check_warehouse_access()} checks that the
#' warehouse can be found and opened.
#'
#' @return \code{TRUE} if you appear to have access to the data warehouse;
#' \code{FALSE} if not. A message also says which.
#'
#' @examples
#' \dontrun{
#' check_warehouse_access()
#' }
#'
#' @export

check_warehouse_access <- function() {
  path <- find_warehouse()

  result <- !is.na(path) && file.access(path, mode = 0) == 0

  if (isTRUE(result)) {
    message("You appear to have access to the Grattan data warehouse at ",
            path, ".")
  } else {
    message(warehouse_not_found_message())
  }

  invisible(result)
}

#' @title Deprecated: check access to the data warehouse on Dropbox
#'
#' @description The Grattan data warehouse has moved from Dropbox to
#' OneDrive. \code{check_dropbox_access()} now calls
#' \code{\link{check_warehouse_access}()}, which should be used instead.
#'
#' @return See \code{\link{check_warehouse_access}}.
#'
#' @export

check_dropbox_access <- function() {
  .Deprecated("check_warehouse_access", package = "grattandata",
              msg = paste("check_dropbox_access() is deprecated, because the",
                          "data warehouse has moved from Dropbox to OneDrive.",
                          "Use check_warehouse_access() instead."))
  check_warehouse_access()
}

#' @title Defunct: find your Dropbox folder
#'
#' @description The Grattan data warehouse has moved from Dropbox to
#' OneDrive, so \code{grattandata} no longer looks for Dropbox. Use
#' \code{\link{get_warehouse_location}()} to find the warehouse.
#'
#' @param type No longer used.
#'
#' @return Nothing: this function always gives an error.
#'
#' @export

get_dropbox_location <- function(type = "business") {
  .Defunct("get_warehouse_location", package = "grattandata",
           msg = paste("get_dropbox_location() is defunct, because the",
                       "data warehouse has moved from Dropbox to OneDrive.",
                       "Use get_warehouse_location() instead."))
}

# Internal helpers -----

# A file that sits at the top of the warehouse's Microdata folder. Looking for
# it, rather than for the SharePoint site's name, means detection keeps
# working if the site or library is renamed.
warehouse_marker <- "_DO NOT DELETE THIS FOLDER_"

is_warehouse <- function(path) {
  file.exists(file.path(path, warehouse_marker))
}

# Returns the path to the Microdata folder, or NA if it can't be found.
find_warehouse <- function(roots = onedrive_roots()) {
  override <- Sys.getenv("R_GRATTANDATA_WAREHOUSE")

  if (nzchar(override)) {
    if (!dir.exists(override)) {
      stop("The R_GRATTANDATA_WAREHOUSE environment variable is set to '",
           override, "', but that folder doesn't exist. Change or unset it ",
           "(e.g. with usethis::edit_r_environ()).", call. = FALSE)
    }
    return(normalizePath(override, winslash = "/"))
  }

  # A synced library may be a OneDrive folder itself, or sit one level down:
  # in a 'SharedLibraries' folder, under an organisation folder on Windows, or
  # as a shortcut added to someone's own OneDrive.
  roots <- as.character(unlist(roots))
  roots <- unique(roots[!is.na(roots) & nzchar(roots)])
  roots <- roots[dir.exists(roots)]
  children <- unlist(lapply(roots, list.dirs, recursive = FALSE,
                            full.names = TRUE))
  folders <- c(roots, children)

  # If only the Microdata folder is synced, rather than the whole library, it's
  # named after the site too, e.g. '<Site> - Microdata' on Windows
  candidates <- c(
    file.path(folders, "Microdata"),
    folders[grepl("Microdata$", basename(folders), ignore.case = TRUE)]
  )

  found <- candidates[vapply(candidates, is_warehouse, logical(1))]

  if (length(found) == 0) {
    return(NA_character_)
  }

  normalizePath(found[1], winslash = "/")
}

onedrive_roots <- function() {
  if (.Platform$OS.type == "windows") {
    onedrive_roots_windows()
  } else {
    onedrive_roots_mac()
  }
}

onedrive_roots_mac <- function(home = path.expand("~")) {
  cloud_storage <- file.path(home, "Library", "CloudStorage")

  cloud_storage_dirs <- list.dirs(cloud_storage, recursive = FALSE,
                                  full.names = TRUE)
  cloud_storage_dirs <- cloud_storage_dirs[grepl("^OneDrive",
                                                 basename(cloud_storage_dirs))]

  # Older versions of OneDrive synced to the home folder
  home_dirs <- list.dirs(home, recursive = FALSE, full.names = TRUE)
  home_dirs <- home_dirs[grepl("^OneDrive", basename(home_dirs))]

  c(cloud_storage_dirs, home_dirs)
}

onedrive_roots_windows <- function(home = Sys.getenv("USERPROFILE"),
                                   registry_paths = onedrive_registry_paths()) {
  env_paths <- Sys.getenv(c("OneDriveCommercial", "OneDrive"))
  env_paths <- env_paths[nzchar(env_paths)]

  # SharePoint libraries are synced to folders named after the organisation
  # in the user folder, e.g. C:/Users/<name>/<Organisation>/<Site> - <Library>
  home_dirs <- list.dirs(home, recursive = FALSE, full.names = TRUE)
  home_dirs <- home_dirs[!basename(home_dirs) %in%
                           c("AppData", "Application Data", "Local Settings",
                             "NetHood", "PrintHood", "Recent", "SendTo",
                             "Templates", "Start Menu", "Cookies")]

  c(registry_paths, env_paths, home_dirs)
}

# OneDrive records the folders it syncs in the registry, under
# HKCU/Software/Microsoft/OneDrive/Accounts. The paths appear as both value
# names (under Tenants) and values (under ScopeIdToMountPointPathCache), so
# collect every name and value that's an existing folder.
onedrive_registry_paths <- function() {
  if (.Platform$OS.type != "windows") {
    return(character(0))
  }

  # readRegistry() only exists in R on Windows, so it's looked up here rather
  # than called as utils::readRegistry(), which R CMD check flags elsewhere
  read_registry <- get("readRegistry", envir = asNamespace("utils"))

  # readRegistry() warns about each value of a type it can't read, such as
  # 64-bit numbers. None of those are paths.
  accounts <- tryCatch(
    suppressWarnings(
      read_registry("Software\\Microsoft\\OneDrive\\Accounts",
                    hive = "HCU", maxdepth = 4)
    ),
    error = function(e) list()
  )

  flatten <- function(x) {
    if (!is.list(x)) {
      return(as.character(x))
    }
    c(names(x), unlist(lapply(x, flatten), use.names = FALSE))
  }

  # as.character() because flatten() gives NULL when OneDrive isn't set up,
  # and dir.exists(NULL) is an error
  paths <- unique(as.character(flatten(accounts)))
  paths <- paths[!is.na(paths) & grepl("^[A-Za-z]:\\\\|^\\\\\\\\", paths)]
  paths[dir.exists(paths)]
}

warehouse_not_found_message <- function() {
  paste0(
    "grattandata could not find the Grattan data warehouse on this computer.\n",
    "* Check that the warehouse's 'Microdata' folder on SharePoint is synced ",
    "with OneDrive.\n",
    "* If it's synced somewhere unusual, set the R_GRATTANDATA_WAREHOUSE ",
    "environment variable to the path of the 'Microdata' folder, ",
    "e.g. in usethis::edit_r_environ()."
  )
}

get_data_path <- function() {
  user_data_path <- Sys.getenv("R_GRATTANDATA_LOCATION")
  warehouse_path <- find_warehouse()

  if (is.na(warehouse_path)) {
    # Data stored elsewhere with add_microdata_location() can still be read
    # without access to the warehouse
    if (nzchar(user_data_path)) {
      return(user_data_path)
    }
    stop(warehouse_not_found_message(), call. = FALSE)
  }

  if (file.access(warehouse_path, mode = 0) != 0) {
    stop("You do not appear to have access to the Grattan data warehouse at ",
         warehouse_path, call. = FALSE)
  }

  c(warehouse_path, user_data_path[nzchar(user_data_path)])
}
