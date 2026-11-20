# 本文に書く統計値の書式
#
# - APA 形式．既定は Pandoc の Markdown（*F*，*η*~p~^2^）．style = "unicode" で F，ηp² のような文字だけの形．
# - 自由度: 整数ならそのまま，補正後の小数は小数 2 桁．F・t は小数 2 桁．効果量は小数 2 桁で先頭の 0 を書かない．
# - p: 先頭の 0 を書かず小数 3 桁．.001 未満は "< .001"，丸めて 1 になるときは "> .999"．

.anovaflow_fmt_df <- function(df) {
  ifelse(is.na(df), "NA", ifelse(abs(df - round(df)) < 1e-8, sprintf("%d", as.integer(round(df))), sprintf("%.2f", df)))
}

.anovaflow_strip0 <- function(s) sub("^(-?)0\\.", "\\1.", s)

.anovaflow_fmt_p <- function(p) {
  ifelse(is.na(p), "= NA",
         ifelse(p < 0.001, "< .001",
                ifelse(round(p, 3) >= 1, "> .999", paste("=", .anovaflow_strip0(sprintf("%.3f", p))))))
}

.anovaflow_fmt_es <- function(x) {
  r <- round(x, 2)
  r[!is.na(r) & r == 0] <- 0   # 数値の誤差で小さな負の値になっても "-.00" と書かない
  ifelse(is.na(x), "NA", .anovaflow_strip0(sprintf("%.2f", r)))
}

# 記号（style ごと）
.anovaflow_sym <- function(what, style) {
  md <- style == "markdown"
  switch(what,
         F = if (md) "*F*" else "F",
         t = if (md) "*t*" else "t",
         p = if (md) "*p*" else "p",
         p_adj = if (md) "*p*~adj~" else "p_adj",
         peta2 = if (md) "*\u03b7*~p~^2^" else "\u03b7p\u00b2",
         geta2 = if (md) "*\u03b7*~G~^2^" else "\u03b7G\u00b2",
         eta2 = if (md) "*\u03b7*^2^" else "\u03b7\u00b2",
         mse = if (md) "*MS*~e~" else "MSe",
         M = if (md) "*M*" else "M",
         SD = if (md) "*SD*" else "SD",
         Mdiff = if (md) "*M*~diff~" else "Mdiff",
         stop("Internal error: unknown symbol."))
}

# F 検定の 1 行
.anovaflow_fmt_f <- function(f, df1, df2, p, es = NULL, es_name = "peta2", style = "markdown", mse = NULL) {
  s <- sprintf("%s(%s, %s) = %.2f", .anovaflow_sym("F", style), .anovaflow_fmt_df(df1), .anovaflow_fmt_df(df2), f)
  if (!is.null(mse)) s <- paste0(s, ", ", .anovaflow_sym("mse", style), " = ", .anovaflow_fmt_mse(mse))
  s <- paste0(s, ", ", .anovaflow_sym("p", style), " ", .anovaflow_fmt_p(p))
  if (!is.null(es)) {
    s <- paste0(s, ", ", .anovaflow_sym(es_name, style), " = ", .anovaflow_fmt_es(es))
  }
  s
}

# t 検定の 1 行（t は絶対値．原版と同じ．調整済みの p を添える）
.anovaflow_fmt_t <- function(t, df, p_adj, style = "markdown") {
  sprintf("%s(%s) = %.2f, %s %s", .anovaflow_sym("t", style), .anovaflow_fmt_df(df), abs(t), .anovaflow_sym("p_adj", style),
          .anovaflow_fmt_p(p_adj))
}

# 平均と SD（"*M* = 12.68, *SD* = 1.93"）
.anovaflow_fmt_msd <- function(m, s, style = "markdown") {
  sprintf("%s = %s, %s = %s", .anovaflow_sym("M", style), formatC(m, format = "f", digits = 2),
          .anovaflow_sym("SD", style), formatC(s, format = "f", digits = 2))
}

# 平均の差と 95% 信頼区間（"*M*~diff~ = 2.41, 95% CI [0.83, 3.99]"）
.anovaflow_fmt_diff <- function(d, lo, hi, style = "markdown") {
  f <- function(x) formatC(x, format = "f", digits = 2)
  sprintf("%s = %s, 95%% CI [%s, %s]", .anovaflow_sym("Mdiff", style), f(d), f(lo), f(hi))
}

# 誤差の平均平方（小数 2 桁．0.01 未満なら有効数字 2 桁）
.anovaflow_fmt_mse <- function(x) {
  if (!is.finite(x)) return("NA")
  if (abs(x) > 0 && abs(x) < 0.01) return(format(signif(x, 2), scientific = FALSE))
  formatC(x, format = "f", digits = 2, big.mark = "")
}
