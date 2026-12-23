load_adgroups_env <- function() {
  if (isNamespaceLoaded("ryandexdirect")) {
    return(asNamespace("ryandexdirect"))
  }

  candidates <- c(
    ".",
    file.path("..", ".."),
    testthat::test_path("..", "..")
  )
  root <- Filter(function(p) file.exists(file.path(p, "R", "yadirGetAdGroups.R")), candidates)[1]
  if (is.na(root)) {
    stop("Could not locate R/yadirGetAdGroups.R")
  }

  suppressPackageStartupMessages(library(httr))
  env <- new.env(parent = globalenv())
  source(file.path(root, "R", "tech_block.R"), local = env)
  source(file.path(root, "R", "yadirGetAdGroups.R"), local = env)
  env
}

test_that("yadirGetAdGroups parses MobileAppAdGroup fields without error", {
  target_env <- load_adgroups_env()

  mock_payload <- list(
    result = list(
      AdGroups = list(
        list(
          Id = 101L,
          Name = "Mobile Group",
          CampaignId = 12345L,
          Type = "MOBILE_APP_AD_GROUP",
          Subtype = "NONE",
          Status = "ACCEPTED",
          ServingStatus = "ELIGIBLE",
          RegionIds = list(225L),
          MobileAppAdGroup = list(
            StoreUrl = "https://play.google.com/store/apps/details?id=com.example",
            TargetDeviceType = "DEVICE_TYPE_MOBILE",
            TargetCarrier = "WI_FI_AND_CELLULAR",
            TargetOperatingSystemVersion = "10.0",
            AppIconModeration = list(
              Status = "ACCEPTED",
              StatusClarification = "Icon approved"
            ),
            AppOperatingSystemType = "ANDROID",
            AppAvailabilityStatus = "AVAILABLE"
          )
        ),
        list(
          Id = 102L,
          Name = "Mobile Group Partial",
          CampaignId = 12345L,
          Type = "MOBILE_APP_AD_GROUP",
          Subtype = "NONE",
          Status = "MODERATION",
          ServingStatus = "ELIGIBLE",
          RegionIds = list(225L),
          MobileAppAdGroup = list(
            StoreUrl = "https://apps.apple.com/app/id123456",
            AppIconModeration = list(
              Status = "MODERATION"
            ),
            AppOperatingSystemType = "IOS",
            AppAvailabilityStatus = "UNPROCESSED"
          )
        ),
        list(
          Id = 103L,
          Name = "Text Group",
          CampaignId = 12345L,
          Type = "TEXT_AD_GROUP",
          Subtype = "NONE",
          Status = "ACCEPTED",
          ServingStatus = "ELIGIBLE",
          RegionIds = list(225L)
        )
      )
    )
  )

  if (isNamespaceLoaded("ryandexdirect")) {
    testthat::local_mocked_bindings(
      POST = function(...) structure(list(), class = "response"),
      stop_for_status = function(x) invisible(x),
      content = function(x, ...) mock_payload,
      .package = "ryandexdirect"
    )
  } else {
    target_env$POST <- function(...) structure(list(), class = "response")
    target_env$stop_for_status <- function(x) invisible(x)
    target_env$content <- function(x, ...) mock_payload
  }

  res <- suppressMessages(
    target_env$yadirGetAdGroups(CampaignIds = 12345L, Login = "test", Token = "dummy")
  )

  expect_s3_class(res, "data.frame")
  expect_equal(nrow(res), 3L)

  expect_equal(res$MobileAppAdGroupStoreUrl[1], "https://play.google.com/store/apps/details?id=com.example")
  expect_equal(res$MobileAppAdGroupTargetDeviceType[1], "DEVICE_TYPE_MOBILE")
  expect_equal(res$MobileAppAdGroupTargetCarrier[1], "WI_FI_AND_CELLULAR")
  expect_equal(res$MobileAppAdGroupTargetOperatingSystemVersion[1], "10.0")
  expect_equal(res$MobileAppAdGroupAppIconModerationStatus[1], "ACCEPTED")
  expect_equal(res$MobileAppAdGroupAppIconModerationStatusClarification[1], "Icon approved")
  expect_equal(res$MobileAppAdGroupAppOperatingSystemType[1], "ANDROID")
  expect_equal(res$MobileAppAdGroupAppAvailabilityStatus[1], "AVAILABLE")

  expect_true(is.na(res$MobileAppAdGroupTargetOperatingSystemVersion[2]))
  expect_equal(res$MobileAppAdGroupAppIconModerationStatus[2], "MODERATION")
  expect_true(is.na(res$MobileAppAdGroupAppIconModerationStatusClarification[2]))
  expect_equal(res$MobileAppAdGroupAppOperatingSystemType[2], "IOS")
  expect_equal(res$MobileAppAdGroupAppAvailabilityStatus[2], "UNPROCESSED")

  expect_true(is.na(res$MobileAppAdGroupTargetOperatingSystemVersion[3]))
  expect_true(is.na(res$MobileAppAdGroupAppIconModerationStatus[3]))
  expect_true(is.na(res$MobileAppAdGroupAppIconModerationStatusClarification[3]))
  expect_true(is.na(res$MobileAppAdGroupAppOperatingSystemType[3]))
  expect_true(is.na(res$MobileAppAdGroupAppAvailabilityStatus[3]))
})
