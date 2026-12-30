skip_if_no_warehouse <- function() {
  skip_if(is.na(find_warehouse()), "Grattan data warehouse not available")
}

# A fake warehouse in a temporary folder, found through the
# R_GRATTANDATA_WAREHOUSE environment variable
local_fake_warehouse <- function(env = parent.frame()) {
  warehouse <- withr::local_tempdir(.local_envir = env)
  file.create(file.path(warehouse, "_DO NOT DELETE THIS FOLDER_"))
  withr::local_envvar(R_GRATTANDATA_WAREHOUSE = warehouse,
                      R_GRATTANDATA_LOCATION = "",
                      .local_envir = env)
  normalizePath(warehouse, winslash = "/")
}
