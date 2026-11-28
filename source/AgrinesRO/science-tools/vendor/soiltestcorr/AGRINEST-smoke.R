library(soiltestcorr)
data("freitas1966", package="soiltestcorr")
results <- list(
  cate_nelson_1965=soiltestcorr::cate_nelson_1965(data=freitas1966, stv=STK, ry=RY, target=90, plot=FALSE),
  cate_nelson_1971=soiltestcorr::cate_nelson_1971(data=freitas1966, stv=STK, ry=RY, plot=FALSE),
  linear_plateau=soiltestcorr::linear_plateau(data=freitas1966, stv=STK, ry=RY, plot=FALSE),
  quadratic_plateau=soiltestcorr::quadratic_plateau(data=freitas1966, stv=STK, ry=RY, plot=FALSE),
  mitscherlich=soiltestcorr::mitscherlich(data=freitas1966, stv=STK, ry=RY, plot=FALSE),
  mod_alcc=soiltestcorr::mod_alcc(data=freitas1966, stv=STK, ry=RY, target=90, plot=FALSE)
)
stopifnot(length(results)==6L, all(vapply(results, function(x) !is.null(x) && !inherits(x, "try-error") && length(x)>0L, logical(1))))
print(results)
