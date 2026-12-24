test_that("yadirGetKeyWords returns the network clicks of the response", {
  payload <- list(result = list(Keywords = list(
    list(Id = 1, StatisticsNetwork = list(Impressions = 50, Clicks = 5)),
    list(Id = 2)
  )))
  local_mocked_bindings(
    POST = function(...) list(headers = list(units = "1/2/3")),
    stop_for_status = function(x, ...) invisible(x),
    content = function(x, ...) payload,
    .package = "ryandexdirect"
  )
  res <- suppressMessages(yadirGetKeyWords(CampaignIds = 10, Token = "dummy"))
  expect_equal(res$StatisticsNetworkImpressions, c(50, NA))
  expect_equal(res$StatisticsNetworkClicks, c(5, NA))
})
