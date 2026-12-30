test_that("parquet functions handle file paths correctly", {
  expect_equal(construct_parquet_path("/some/path/to/data.dta"),
               "/some/path/to/parquet/data.parquet")

  expect_false(parquet_exists("/non/existent/file.dta"))
})

test_that("read_microdata() writes and reads parquet and fst copies", {
  skip_on_cran()

  warehouse <- local_fake_warehouse()
  dir.create(file.path(warehouse, "survey"))
  csv_path <- file.path(warehouse, "survey", "survey_data.csv")
  write.csv(data.frame(x = 1:10, y = letters[1:10]), csv_path,
            row.names = FALSE)

  # Copies are only written when asked for
  original <- suppressMessages(read_microdata("survey_data.csv"))
  expect_false(parquet_exists(csv_path))
  expect_false(fst_exists(csv_path))

  suppressMessages(read_microdata("survey_data.csv", write_fast = "parquet"))
  expect_true(parquet_exists(csv_path))

  from_parquet <- suppressMessages(read_microdata("survey_data.csv",
                                                  fast = TRUE))
  expect_equal(as.data.frame(original), as.data.frame(from_parquet),
               ignore_attr = TRUE)

  # fst is preferred when both copies exist
  suppressMessages(read_microdata("survey_data.csv", write_fast = "fst"))
  expect_true(fst_exists(csv_path))
  expect_message(read_microdata("survey_data.csv", fast = TRUE),
                 "fst/survey_data.fst")
})

test_that("the parquet folder doesn't create duplicate matches", {
  skip_on_cran()

  warehouse <- local_fake_warehouse()
  csv_path <- file.path(warehouse, "sales.csv")
  write.csv(data.frame(x = 1:3), csv_path, row.names = FALSE)
  suppressMessages(read_microdata("sales.csv", write_fast = "parquet"))

  expect_equal(find_filename("sales"), csv_path)
  expect_equal(find_filename("sales.parquet"),
               file.path(warehouse, "parquet", "sales.parquet"))
})

test_that("reading a parquet file directly doesn't make a copy of it", {
  skip_on_cran()

  warehouse <- local_fake_warehouse()
  arrow::write_parquet(data.frame(x = 1:3),
                       file.path(warehouse, "property.parquet"))

  suppressMessages(read_microdata("property.parquet", write_fast = "fst"))

  expect_false(dir.exists(file.path(warehouse, "fst")))
})

test_that("an existing parquet copy isn't rewritten", {
  skip_on_cran()

  warehouse <- local_fake_warehouse()
  csv_path <- file.path(warehouse, "sales.csv")
  write.csv(data.frame(x = 1:3), csv_path, row.names = FALSE)
  suppressMessages(read_microdata("sales.csv", write_fast = "parquet"))
  modified <- file.mtime(construct_parquet_path(csv_path))

  Sys.sleep(1.1)
  suppressMessages(read_microdata("sales.csv", write_fast = "parquet"))

  expect_equal(file.mtime(construct_parquet_path(csv_path)), modified)
})

test_that("write_fast is checked, and write_fst still works", {
  skip_on_cran()

  warehouse <- local_fake_warehouse()
  csv_path <- file.path(warehouse, "sales.csv")
  write.csv(data.frame(x = 1:3), csv_path, row.names = FALSE)

  expect_error(read_microdata("sales.csv", write_fast = "feather"),
               "write_fast")

  expect_warning(suppressMessages(read_microdata("sales.csv",
                                                 write_fst = TRUE)),
                 "deprecated")
  expect_true(fst_exists(csv_path))
})
