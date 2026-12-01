skip_on_cran()

skip_if_not_installed("modeltests")
library(modeltests)

skip_if_not_installed("survey")
suppressPackageStartupMessages(library(survey))

skip_if_not_installed("MASS")

data("housing", package = "MASS")
design <- svydesign(ids = ~1, weights = ~Freq, data = housing)
fit <- svyolr(Sat ~ Infl + Type + Cont, design = design)

data("api", package = "survey")
dstrat <- svydesign(
  id = ~1,
  strata = ~stype,
  weights = ~pw,
  data = apistrat,
  fpc = ~fpc
)
fit_svyglm <- svyglm(
  formula = sch.wide ~ ell + meals + mobility,
  design = dstrat,
  family = quasibinomial()
)


test_that("survey tidier arguments", {
  # check_arguments(tidy.svyolr)
  check_arguments(glance.svyolr)
})

test_that("tidy.svyolr", {
  td2 <- tidy(fit, conf.int = TRUE, exponentiate = TRUE)
  check_tidy_output(td2)
})

test_that("glance.svyolr", {
  gl <- glance(fit)
  check_glance_outputs(gl)
  check_dims(gl, 1, 3)
})

test_that("glance.svyglm: make sure `nobs` is there", {
  gl <- glance(fit_svyglm)
  check_glance_outputs(gl)
  check_dims(gl, 1, 7)
  expect_true("nobs" %in% colnames(glance(fit_svyglm)))
})

test_that("conf.int merging regression test (#804)", {
  expect_no_error(tidy(fit_svyglm, conf.int = TRUE))
})

test_that("tidy.svyglm uses ddf for p-values and intervals", {
  fit <- svyglm(sch.wide ~ mobility, design = dstrat, family = quasibinomial())
  for (df in c(5, Inf)) {
    p <- unname(coef(summary(fit, df.resid = df))[, 4])
    ci <- unname(confint(fit, ddf = df))
    td <- tidy(fit, conf.int = TRUE, ddf = df)

    expect_equal(td$p.value, p)
    expect_equal(td$conf.low, ci[, 1])
    expect_equal(td$conf.high, ci[, 2])
    expect_equal(tidy(fit, ddf = df)$p.value, p)
  }
})

test_that("tidy.svyglm keeps coefficient-specific degrees of freedom", {
  skip_if_not_installed("survey", minimum_version = "4.5")
  design <- svydesign(ids = ~dnum, weights = ~pw, data = apiclus1, fpc = ~fpc)
  fit <- svyglm(api00 ~ ell, design, std.errors = "Bell-McCaffrey", degf = TRUE)
  ci <- confint(fit)
  td <- tidy(fit, conf.int = TRUE)

  expect_equal(as.numeric(td$conf.low), unname(ci[, 1]))
  expect_equal(as.numeric(td$conf.high), unname(ci[, 2]))
})
