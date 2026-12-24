test_that("yadirGetKeyWords sends at most 10 campaign ids per request", {
  payload <- list(result = list(Keywords = list(list(Id = 1))))
  bodies <- list()
  local_mocked_bindings(
    POST = function(url, ..., body) {
      bodies[[length(bodies) + 1]] <<- body
      list(headers = list(units = "1/2/3"))
    },
    stop_for_status = function(x, ...) invisible(x),
    content = function(x, ...) payload,
    .package = "ryandexdirect"
  )
  for (n in c(10, 11, 21, 25)) {
    bodies <- list()
    ids <- 100 + seq_len(n)
    suppressMessages(yadirGetKeyWords(CampaignIds = ids, Token = "dummy"))
    sent <- lapply(bodies, function(b) {
      as.numeric(jsonlite::fromJSON(b)$params$SelectionCriteria$CampaignIds)
    })
    expect_true(all(lengths(sent) <= 10))
    expect_equal(unlist(sent), ids)
  }
})
