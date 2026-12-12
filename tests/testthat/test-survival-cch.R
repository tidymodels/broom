skip_on_cran()

skip_if_not_installed("modeltests")
library(modeltests)

skip_if_not_installed("survival")
suppressPackageStartupMessages(library(survival))

subcoh <- nwtco$in.subcohort
selccoh <- with(nwtco, rel == 1 | subcoh == 1)
ccoh.data <- nwtco[selccoh, ]
ccoh.data$subcohort <- subcoh[selccoh]
ccoh.data$histol <- factor(ccoh.data$histol, labels = c("FH", "UH"))
ccoh.data$stage <-
  factor(ccoh.data$stage, labels = c("I", "II", "III", "IV"))
ccoh.data$age <- ccoh.data$age / 12

fit <- cch(
  Surv(edrel, rel) ~ stage + histol + age,
  data = ccoh.data,
  subcoh = ~subcohort,
  id = ~seqno,
  cohort.size = 4028
)

test_that("cch tidier arguments", {
  check_arguments(tidy.cch, strict = FALSE)
  check_arguments(glance.cch)
})

test_that("tidy.cch", {
  td <- tidy(fit)
  check_tidy_output(td)
})

test_that("tidy.cch can omit confidence intervals and exponentiate estimates", {
  td <- tidy(fit)
  expect_equal(
    tidy(fit, conf.int = FALSE),
    td[setdiff(names(td), c("conf.low", "conf.high"))]
  )

  ratios <- tidy(fit, conf.level = 0.8, exponentiate = TRUE)
  interval <- stats::confint(fit, level = 0.8)
  expect_equal(ratios$estimate, unname(exp(stats::coef(fit))))
  expect_equal(ratios$conf.low, unname(exp(interval[, 1L])))
  expect_equal(ratios$conf.high, unname(exp(interval[, 2L])))
  expect_identical(ratios$std.error, td$std.error)
})

test_that("glance.cch", {
  gl <- glance(fit)
  check_glance_outputs(gl)
})
