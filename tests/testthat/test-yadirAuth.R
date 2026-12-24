test_that("yadirAuth refreshes a token with the refresh_token grant", {
  token_dir <- tempfile()
  dir.create(token_dir)
  token <- structure(list(refresh_token = "old", expire_at = Sys.time() + 5 * 86400),
                     class = "yadir_token")
  save(token, file = file.path(token_dir, "test.yadirAuth.RData"))
  sent <- NULL
  local_mocked_bindings(
    POST = function(url, ..., body) {
      sent <<- body
    },
    .package = "httr"
  )
  local_mocked_bindings(
    content = function(x, ...) list(access_token = "new", expires_in = 3600),
    .package = "ryandexdirect"
  )

  res <- suppressMessages(yadirAuth(Login = "test", TokenPath = token_dir))

  # RFC 6749, section 6
  expect_equal(sent$grant_type, "refresh_token")
  expect_equal(sent$refresh_token, "old")
  expect_equal(res$access_token, "new")
})
