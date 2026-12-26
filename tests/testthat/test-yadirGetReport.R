load_report_env <- function() {
  if (isNamespaceLoaded("ryandexdirect")) {
    return(asNamespace("ryandexdirect"))
  }

  candidates <- c(
    ".",
    file.path("..", ".."),
    testthat::test_path("..", "..")
  )
  root <- Filter(function(p) file.exists(file.path(p, "R", "yadirGetReportFun.R")), candidates)[1]
  if (is.na(root)) {
    stop("Could not locate R/yadirGetReportFun.R")
  }

  suppressPackageStartupMessages(library(httr))
  env <- new.env(parent = globalenv())
  source(file.path(root, "R", "tech_block.R"), local = env)
  source(file.path(root, "R", "yadirGetReportFun.R"), local = env)
  source(file.path(root, "R", "yadirGetReport.R"), local = env)
  env
}

make_tsv_response <- function(tsv_text) {
  structure(
    list(
      url = "https://api.direct.yandex.com/v5/reports",
      status_code = 200L,
      headers = list(
        "content-type" = "text/tab-separated-values; charset=utf-8",
        requestid = "test-req-1"
      ),
      content = charToRaw(enc2utf8(tsv_text))
    ),
    class = "response"
  )
}

test_that("yadirGetReport preserves rows and literal quotes in Query and Criteria", {
  target_env <- load_report_env()

  tsv <- paste(
    "Query\tCriteria\tCampaignName\tImpressions\tClicks",
    "\"купить телефон\t\"купить телефон\"\tCamp 1\t100\t10",
    "телефон\"\tтелефон\"\tCamp 2\t200\t20",
    "купить \"iphone\" 15\t\"купить iphone\"\tCamp 3\t300\t30",
    "обычный запрос\tобычный запрос\tCamp 4\t400\t40",
    sep = "\n"
  )

  mock_resp <- make_tsv_response(tsv)
  if (isNamespaceLoaded("ryandexdirect")) {
    testthat::local_mocked_bindings(
      POST = function(...) mock_resp,
      .package = "ryandexdirect"
    )
  } else {
    target_env$POST <- function(...) mock_resp
  }

  res <- suppressMessages(
    target_env$yadirGetReport(
      ReportType = "SEARCH_QUERY_PERFORMANCE_REPORT",
      FieldNames = c("Query", "Criteria", "CampaignName", "Impressions", "Clicks"),
      Login = "test",
      Token = "dummy"
    )
  )

  expect_s3_class(res, "data.frame")
  expect_equal(nrow(res), 4L)
  expect_equal(
    res$Query,
    c("\"купить телефон", "телефон\"", "купить \"iphone\" 15", "обычный запрос")
  )
  expect_equal(
    res$Criteria,
    c("\"купить телефон\"", "телефон\"", "\"купить iphone\"", "обычный запрос")
  )
  expect_equal(res$CampaignName, c("Camp 1", "Camp 2", "Camp 3", "Camp 4"))
  expect_equal(res$Impressions, c(100, 200, 300, 400))
  expect_equal(res$Clicks, c(10, 20, 30, 40))
})

test_that("yadirGetReport does not merge subsequent rows after an unmatched leading quote", {
  target_env <- load_report_env()

  rows <- c(
    "Query\tCampaignName\tImpressions\tClicks",
    "\"unmatched quote query\tCamp 1\t10\t1",
    paste0("normal query ", seq_len(1200), "\tCampaign Name Example\t20\t2")
  )
  mock_resp <- make_tsv_response(paste(rows, collapse = "\n"))

  if (isNamespaceLoaded("ryandexdirect")) {
    testthat::local_mocked_bindings(
      POST = function(...) mock_resp,
      .package = "ryandexdirect"
    )
  } else {
    target_env$POST <- function(...) mock_resp
  }

  res <- suppressMessages(
    target_env$yadirGetReport(
      ReportType = "SEARCH_QUERY_PERFORMANCE_REPORT",
      FieldNames = c("Query", "CampaignName", "Impressions", "Clicks"),
      Login = "test",
      Token = "dummy"
    )
  )

  expect_equal(nrow(res), 1201L)
  expect_equal(res$Query[1], "\"unmatched quote query")
  expect_true(all(nchar(res$Query) < 100L))
})
