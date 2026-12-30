

test_that("read_microdata loads SIH 2015-16", {
  skip_if_no_warehouse()
  skip_on_cran()

  sih_15_16 <- read_microdata("SIH15BH.dta")

  expect_s3_class(sih_15_16, "tbl_df")

  expect_equal(nrow(sih_15_16), 17768)

  sih_15_16_mixed_case <- read_microdata("sIh15bH.dta")

  expect_true(all.equal(sih_15_16, sih_15_16_mixed_case))

  sih_15_16_withpath <- read_microdata("abs/SIH/2015-16/Stata/SIH15BH.dta")

  expect_true(all.equal(sih_15_16, sih_15_16_withpath))
})

test_that("read_microdata fails with multiple matches", {
  skip_if_no_warehouse()
  skip_on_cran()

  expect_error(read_microdata("SIH15BH"))
})

test_that("read_microdata fails with no matches", {
  skip_if_no_warehouse()
  skip_on_cran()

  fake_filename <- paste0(paste0(sample(letters, 10), collapse = ""), ".dta")

  expect_error(read_microdata(fake_filename))
})

test_that("read_microdata fails with non-character filename", {
  skip_if_no_warehouse()
  skip_on_cran()

  expect_error(read_microdata(1))
})


test_that("read_microdata fails with vector input to filename", {
  skip_if_no_warehouse()
  skip_on_cran()

  expect_error(read_microdata(c("SIH15bh.dta", "SIH15bp.dta")))
})
