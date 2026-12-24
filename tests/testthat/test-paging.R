test_that("the next page starts after the last object of the previous page", {
  bodies <- list()
  # 11 pages, as for more than 100000 objects
  page <- function() {
    item <- list(list(Id = length(bodies)))
    result <- list(Campaigns = item, AdGroups = item, Ads = item, Keywords = item)
    if (length(bodies) < 11) result$LimitedBy <- 10000L * length(bodies)
    list(result = result)
  }
  local_mocked_bindings(
    tech_auth = function(...) "dummy",
    POST = function(url, ..., body) {
      bodies[[length(bodies) + 1]] <<- body
      list(headers = list(units = "1/2/3"))
    },
    stop_for_status = function(x, ...) invisible(x),
    content = function(x, ...) page(),
    req_perform = function(req, ...) {
      bodies[[length(bodies) + 1]] <<- jsonlite::toJSON(req$body$data, auto_unbox = TRUE)
    },
    resp_body_json = function(resp, ...) page(),
    .package = "ryandexdirect"
  )
  calls <- list(
    function() yadirGetCampaign(Logins = "login"),
    function() yadirGetCampaignList(Logins = "login"),
    function() yadirGetAdGroups(CampaignIds = 1),
    function() yadirGetAds(CampaignIds = 1),
    function() yadirGetKeyWords(CampaignIds = 1)
  )
  for (call in calls) {
    bodies <- list()
    capture.output(suppressWarnings(suppressMessages(call())))
    offsets <- sub('.*"Offset": *([^}[:space:]]+).*', "\\1", unlist(bodies))
    expect_equal(offsets, sprintf("%d", 10000L * 0:10))
  }
})
