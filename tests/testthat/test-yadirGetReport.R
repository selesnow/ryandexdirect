test_that("yadirGetReport rejects FetchBy without DateRangeType CUSTOM_DATE", {
  calls <- 0
  local_mocked_bindings(
    yadirGetReportFun = function(...) {
      calls <<- calls + 1
      data.frame(Clicks = 1)
    },
    .package = "ryandexdirect"
  )

  expect_error(
    suppressMessages(yadirGetReport(DateRangeType = "LAST_30_DAYS", FetchBy = "week",
                                    Login = "test", Token = "dummy")),
    "CUSTOM_DATE"
  )
  expect_error(
    suppressMessages(yadirGetReport(DateFrom = NULL, FetchBy = "week",
                                    Login = "test", Token = "dummy")),
    "existing DateFrom and DateTo"
  )
  expect_equal(calls, 0)

  res <- suppressMessages(yadirGetReport(DateFrom = "2024-01-01", DateTo = "2024-01-14",
                                         FetchBy = "week", Login = "test", Token = "dummy"))
  expect_equal(nrow(res), 2)
})
