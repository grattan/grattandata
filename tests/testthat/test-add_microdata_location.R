test_that("read_microdata() can load non-warehouse data from path defined with add_microdata_location()", {
  skip_on_cran()

  temp_dir <- withr::local_tempdir()
  withr::local_envvar(R_GRATTANDATA_LOCATION = "")
  temp_data <- file.path(temp_dir, "non_warehouse_data.csv")

  fake_data <- data.frame(x = sample(0:9, size = 1000, replace = TRUE))
  write.csv(fake_data, temp_data, row.names = FALSE)

  manually_loaded_data <- rio::import(temp_data, setclass = "tbl_df")

  add_microdata_location(path = temp_dir)

  loaded_with_package <- suppressMessages(read_microdata(basename(temp_data)))

  expect_equal(manually_loaded_data, loaded_with_package)
})
