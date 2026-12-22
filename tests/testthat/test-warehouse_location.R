make_warehouse <- function(path) {
  dir.create(path, recursive = TRUE)
  file.create(file.path(path, "_DO NOT DELETE THIS FOLDER_"))
  normalizePath(path, winslash = "/")
}

test_that("the warehouse is found in a synced library or one level below", {
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = "")
  root <- withr::local_tempdir()

  library_dir <- file.path(root, "OneDrive-Org-Site")
  expected <- make_warehouse(file.path(library_dir, "Microdata"))
  expect_equal(find_warehouse(roots = library_dir), expected)

  org_dir <- file.path(root, "Organisation")
  expected <- make_warehouse(file.path(org_dir, "Site - Library", "Microdata"))
  expect_equal(find_warehouse(roots = org_dir), expected)
})

test_that("the warehouse is found when only its Microdata folder is synced", {
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = "")
  root <- withr::local_tempdir()

  # As on Windows: <Organisation>/<Site> - Microdata
  org_dir <- file.path(root, "Organisation")
  expected <- make_warehouse(file.path(org_dir, "Site - Microdata"))
  expect_equal(find_warehouse(roots = org_dir), expected)

  # As when the folder itself is listed in the registry
  expect_equal(find_warehouse(roots = expected), expected)

  # As on a Mac: OneDrive-<Organisation>-<Site>-Microdata
  mac_dir <- file.path(root, "OneDrive-Org-Site-Microdata")
  expected <- make_warehouse(mac_dir)
  expect_equal(find_warehouse(roots = mac_dir), expected)
})

test_that("a Microdata folder without the marker file isn't the warehouse", {
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = "")
  root <- withr::local_tempdir()
  dir.create(file.path(root, "Microdata"))
  dir.create(file.path(root, "Site - Microdata"))

  expect_true(is.na(find_warehouse(roots = root)))
  expect_true(is.na(find_warehouse(roots = file.path(root, "missing"))))
  expect_true(is.na(find_warehouse(roots = character(0))))
  expect_true(is.na(find_warehouse(roots = NULL)))
  expect_true(is.na(find_warehouse(roots = c(NA, ""))))
})

test_that("R_GRATTANDATA_WAREHOUSE overrides the search", {
  root <- withr::local_tempdir()
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = root)
  expect_equal(find_warehouse(roots = character(0)),
               normalizePath(root, winslash = "/"))

  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = file.path(root, "missing"))
  expect_error(find_warehouse(), "R_GRATTANDATA_WAREHOUSE")
})

test_that("OneDrive folders are found on a Mac", {
  home <- withr::local_tempdir()
  cloud <- file.path(home, "Library", "CloudStorage")
  dir.create(file.path(cloud, "OneDrive-Org-Site"), recursive = TRUE)
  dir.create(file.path(cloud, "GoogleDrive-someone"))
  dir.create(file.path(home, "OneDrive - Org"))
  dir.create(file.path(home, "Documents"))

  roots <- basename(onedrive_roots_mac(home = home))

  expect_setequal(roots, c("OneDrive-Org-Site", "OneDrive - Org"))
})

test_that("folders are found on Windows", {
  home <- withr::local_tempdir()
  dir.create(file.path(home, "Organisation"))
  dir.create(file.path(home, "AppData"))
  withr::local_envvar(OneDriveCommercial = "", OneDrive = "",
                      R_GRATTANDATA_WAREHOUSE = "")

  roots <- onedrive_roots_windows(home = home,
                                  registry_paths = "C:/registry/path")

  expect_true("C:/registry/path" %in% roots)
  expect_true(file.path(home, "Organisation") %in% roots)
  expect_false(file.path(home, "AppData") %in% roots)

  # Without OneDrive there's nothing in the registry
  roots <- onedrive_roots_windows(home = home, registry_paths = NULL)
  expect_true(is.na(find_warehouse(roots = roots)))
})

test_that("data stored elsewhere can be read without the warehouse", {
  user_dir <- withr::local_tempdir()
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = "",
                      R_GRATTANDATA_LOCATION = user_dir)
  local_mocked_bindings(onedrive_roots = function() character(0))

  expect_equal(get_data_path(), user_dir)

  withr::local_envvar(R_GRATTANDATA_LOCATION = "")
  expect_error(get_data_path(), "could not find the Grattan data warehouse")
  expect_error(get_warehouse_location(), "R_GRATTANDATA_WAREHOUSE")
  expect_false(suppressMessages(check_warehouse_access()))
})

test_that("Dropbox functions are deprecated or defunct", {
  warehouse <- local_fake_warehouse()

  expect_warning(suppressMessages(check_dropbox_access()), "deprecated")
  expect_error(get_dropbox_location(), "defunct")
})

test_that("check_warehouse_access() finds the real warehouse", {
  skip_on_cran()
  skip_if_no_warehouse()

  expect_message(check_warehouse_access(),
                 "You appear to have access to the Grattan data warehouse")
  expect_true(dir.exists(get_warehouse_location()))
})
