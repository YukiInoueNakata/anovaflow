# 関数と引数の一覧

anovaflow
の関数と引数を，日本語でまとめました．それぞれの関数のくわしい説明（英語）は，上のメニューの「関数」にあります．R
の中では
[`?anovaflow`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
のように `?` を付けて関数の名前を打つと見られます．

## 関数の一覧

| 関数 | すること | いつ使うか |
|----|----|----|
| [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md) | データを確かめる（分析はしない） | 分析の前 |
| [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) | 分散分析と下位検定をまとめて行う | 分析 |
| [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md) | 取り出せる結果の ID の一覧 | ID を調べるとき |
| [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) | 本文に書く統計値の 1 行 | 論文の本文 |
| [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md) | 表（gt） | 論文の表 |
| [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md) | 図（ggplot） | 論文の図 |
| [`anovaflow_report()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_report.md) | 見出しつきで表・図・統計値を順に出す | R Markdown でまとめて出すとき |
| [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) | 1 つの表か図をファイルに保存 | Word・Excel・画像にするとき |
| [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md) | すべての表と図をまとめて保存 | まとめて渡すとき |
| [`anovaflow_relabel()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_relabel.md) | 要因名・水準名・従属変数名の表示を変える | 表示を日本語などにするとき |
| [`anovaflow_label_template()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_label_template.md) | ラベル辞書のひな形（CSV）を書き出す | 表示の名前を Excel で書くとき |

練習用のデータ: `anovaflow_example`（被験者間 2 ＋ 被験者内
1），`anovaflow_between`（被験者間 3），`anovaflow_within2`（被験者内 2
＋ 被験者間 1），`anovaflow_within3`（被験者内 3）．

## anovaflow()・anovaflow_check(): 分析とデータの確認

[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
は
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
と同じ引数を受け取ります（分析の設定の引数は除く）．

### データと計画

| 引数 | 既定 | 意味 |
|----|----|----|
| `data` | （必須） | データの名前 |
| `dv` | なし | 従属変数．被験者間だけ・long のデータでは得点の列．wide で被験者内の要因があるときは従属変数に付ける名前（省くと `y`）．複数なら `c(a, b)` |
| `between` | なし | 被験者間の要因の列．複数なら `c(group, sex)` |
| `within` | なし | wide: 被験者内の条件の列（`pre:follow` のように範囲でも，`-id` のように「id 以外」でも）．long: 被験者内の要因の列 |
| `id` | なし | 参加者の番号の列．long では必須 |
| `format` | `"wide"` | データの形．縦長なら `"long"` |
| `within_names` | なし | wide の被験者内の要因の名前（例 `"time"`，`c("word", "delay")`）．省くと列の名前から推し量って仮の名前を付ける |
| `names_sep` | `"_"` | wide の列の名前で，水準を区切る文字 |
| `names_pattern` | なし | 区切りの無い列の名前を分ける正規表現（`( )` 1 つが 1 つの要因） |
| `columns` | なし | 列と水準の対応表（データフレームか CSV のファイル名） |
| `within_levels` | なし | 列の並び順で水準を決めるときの水準の名前（例 `list(B = c("b1", "b2"), C = c("c1", "c2"))`） |
| `labels` | なし | 表示のためのラベル辞書（[表示の名前を変える](https://yukiinouenakata.github.io/anovaflow/articles/labels.md)） |
| `lang` | R の言語 | 表・図・報告の言語．`"ja"` か `"en"`．`options(anovaflow.lang = )` でも決められる |

### 値の読み方

| 引数 | 既定 | 意味 |
|----|----|----|
| `na_strings` | なし | 欠損とみなす文字（例 `c("欠席", "-")`） |
| `decimal_mark` | `"."` | 小数点の文字．`"1,5"` のように書くデータなら `","` |
| `big_mark` | `""` | 桁区切りの文字．`"1,234"` のように書くデータなら `","` |
| `non_numeric` | `"missing"` | 数値に変えられない値の扱い．`"missing"` は欠損にして警告，`"stop"` は止める |
| `min_n` | 2 | 被験者間のセルに要る最少の人数 |
| `small_cell` | `"stop"` | セルの人数が `min_n` より少ないとき．`"stop"` は止める，`"warn"` は警告だけ |

### 分析の設定（`anovaflow()` だけ）

| 引数 | 既定 | 意味 |
|----|----|----|
| `type` | 3 | 平方和のタイプ．3 か 2 |
| `post_alpha` | .05 | 下位検定（単純主効果・多重比較）に進む基準の *p*．すべての効果で下位検定をするなら 1 |
| `posthoc` | `"shaffer"` | 多重比較の *p* の調整．`"holm"`，`"bonferroni"`，`"none"` |
| `posthoc_welch` | なし | 多重比較を Welch 型にするか．なし（`NULL`）なら `check` に従う |
| `sphericity` | `"gg"` | 球面性の補正．`"gg"`（いつも Greenhouse-Geisser），`"none"`（補正しない），`"hf"`（Huynh-Feldt），`"cm"`（Chi-Muller），`"lb"`（下限），`"auto_gg"`（検定が有意な効果だけ GG） |
| `sph_test` | `"mauchly"` | 球面性の検定．`"mendoza"` は Mendoza の多標本の検定 |
| `sph_alpha` | .05 | `sphericity = "auto_gg"` のときの検定の基準 |
| `check` | `FALSE` | `TRUE` で前提の確認を表示し，等分散性の検定が *p* \< .05 なら Welch 型の多重比較にする |
| `measured` | なし | 測っただけの（操作していない）要因（例 `sex`）．一般化 η² の計算に使う |
| `error_term` | `"auto"` | 被験者間だけの計画の単純主効果の誤差．`"auto"` は全体の誤差，`"subset"` はその条件のデータだけの誤差 |
| `y_range` | なし | 尺度の範囲（例 `c(1, 7)`）．図の縦軸の既定になる |

### anovaflow_check() だけの引数

| 引数       | 既定    | 意味                                  |
|------------|---------|---------------------------------------|
| `show_all` | `FALSE` | `TRUE` で従属変数の値の度数の表も出す |

## anovaflow_list(): 結果の一覧

`anovaflow_list(res)` の 1 つだけです．`id`（結果の
ID），`kind`（種類），`forms`（作れるもの: `stat` 本文の統計値，`table`
表，`fig` 図），`usage`（呼び出し方の例）の列を返します．

## anovaflow_stat(): 本文の統計値

| 引数 | 既定 | 意味 |
|----|----|----|
| `res` | （必須） | [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) の結果 |
| `id` | なし | 結果の ID（例 `"anova/group:time"`）．`"desc/group=training"` で平均と標準偏差，`"diff/group@time=post"` で 2 水準の効果の平均の差と 95% 信頼区間 |
| `effect`，`at`，`pair` | なし | ID の代わりに部品で指す（例 `effect = "time", at = list(group = "training")`） |
| `dv` | なし | 従属変数が 2 つ以上あるときの従属変数の名前 |
| `es` | `"peta2"` | 効果量．`"geta2"`（一般化 η²），`"eta2"`，`"none"` |
| `mse` | `TRUE` | *MS*<sub>e</sub>（誤差の平均平方）を入れる．`options(anovaflow.mse = FALSE)` で既定を変えられる |
| `style` | `"markdown"` | `"unicode"` で R Markdown を使わない文字にする |

## anovaflow_table(): 表

| 引数 | 既定 | 意味 |
|----|----|----|
| `res`，`id` | `id = "desc"` | 結果と ID．`"desc"`（記述統計），`"anova"`（分散分析表），`"simple/..."`，`"mc/..."` |
| `dv`，`effect`，`at`，`pair` | なし | [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) と同じ |
| `title` | 自動 | タイトル．文字で差し替え，`FALSE` で消す |
| `title_n` | `TRUE` | タイトルの後ろに (*N* = ●) を付ける |
| `number` | `TRUE` | タイトルの上の「Table」の行．数字で「Table 2」，`FALSE` で消す |
| `style` | `"jpa"` | 罫線．`"jpa"`（日本心理学会の見本．一番上が太い），`"apa"`（すべて同じ細さ） |
| `digits` | 2 | 小数の桁 |
| `show_n` | `TRUE` | 記述統計の表に (*n* = ●) を出す |
| `table_rows`，`table_cols` | 自動 | 記述統計の表の行と列に置く要因 |
| `stats` | `"side"` | 平均と SD の置き方．`"stack"`（SD を下に），`"cell"`（1 つのセルに） |
| `factor_heads` | `"side"` | 列の要因名の置き方．`"combined"`，`"each"` |
| `gap` | 2 | 列のまとまりのあいだのすき間（mm）．0 ですき間なし |
| `spanner_lines` | `TRUE` | まとまりの見出しの下に線を引く |
| `stub_label` | 自動 | 左端の列の見出し |
| `font` | Times New Roman と游明朝 | 英数字と日本語の字体．`NULL` で gt の既定 |

## anovaflow_fig(): 図

| 引数 | 既定 | 意味 |
|----|----|----|
| `res`，`id` | `id = "desc"` | 結果と ID |
| `dv`，`effect`，`at` | なし | [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) と同じ |
| `error` | `"sd"` | エラーバー．`"se"`（標準誤差），`"ci"`（95% 信頼区間），`"cin"`（正規化した信頼区間），`"cind"`（差分調整した正規化信頼区間） |
| `type` | `"line"` | 図の種類．`"bar"`（棒），`"box"`（箱ひげ），`"violin"`（バイオリン） |
| `fig_x`，`fig_trace`，`fig_panel` | 自動 | 横軸・線（凡例）・パネルに置く要因 |
| `points` | `FALSE` | 一人ひとりの値を重ねる |
| `show_n` | `TRUE` | 被験者間の水準に (*n* = ●) を出す |
| `sig_lines` | `TRUE` | 多重比較の図で，有意な組を線と星で結ぶ |
| `y_range` | [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) の `y_range` | 縦軸にする尺度の範囲（例 `c(1, 7)`）．範囲を超えるエラーバーは端で切り，注に範囲と最小値・最大値を書く |

## anovaflow_report(): 見出しつきの出力（R Markdown）

| 引数 | 既定 | 意味 |
|----|----|----|
| `res` | （必須） | 結果 |
| `level` | 2 | 従属変数の見出しの深さ（2 なら `##`） |
| `sections` | すべて | 出す節．`"desc"`，`"anova"`，`"followup"`，`"check"` |
| `table`，`fig` | `TRUE` | 表と図を出す |
| `fig_dir` | `"anovaflow_figs"` | 図のファイルを置くフォルダ |
| `fig_width`，`fig_height` | 5，3.5 | 図の大きさ（インチ） |
| `split` | `"effect"` | 下位検定の表の分け方．`"none"`，`"condition"` |

チャンクに `results = "asis"` を付けて使います．

## anovaflow_save()・anovaflow_save_all(): 保存

| 引数 | 既定 | 意味 |
|----|----|----|
| `res` | （必須） | 結果．[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) には，手を加えた表や図をそのまま渡してもよい |
| `id` | （[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) で必須） | 保存する結果の ID |
| `file` | （[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) で必須） | ファイル名．拡張子で形が決まる: `.docx`（Word），`.xlsx`（Excel），`.png`，`.svg`，`.pdf`，`.html` |
| `what` | 自動 | `"table"` か `"fig"`．画像のときに表を保存するなら `"table"` |
| `width`，`height`，`dpi` | 5，3.5，300 | 図の大きさ（インチ）と解像度 |
| `overwrite` | `FALSE` | 同じ名前のファイルがあるとき上書きする |
| `...` |  | [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md) か [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md) に渡す引数（例 `error = "cind"`） |
| `dir` | （[`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md) で必須） | 保存するフォルダ |
| `format` | `c("docx", "png", "svg")` | [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md) の形．`"xlsx"` で 1 つの Excel のファイル |

## anovaflow_relabel()・anovaflow_label_template(): 表示の名前

| 関数と引数 | 意味 |
|----|----|
| `anovaflow_relabel(res, labels)` | `labels` はリスト・CSV のファイル名・表（列 `kind`，`factor`，`level`，`label`） |
| `anovaflow_label_template(res, file)` | すべての要因・水準・従属変数を並べたひな形．`file` を省くと表を返すだけ |

## まとめて変える設定（options）

R を起動したあと最初に実行しておくと，以後の既定が変わります．

| 設定 | 意味 |
|----|----|
| `options(anovaflow.lang = "en")` | 表・図・報告の言語 |
| `options(anovaflow.mse = FALSE)` | [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) で *MS*<sub>e</sub> を出さない |
| `options(anovaflow.number = FALSE)` | 表の「Table」の行を出さない |
| `options(anovaflow.title_case = FALSE)` | 英語のタイトルの頭文字を大文字にしない |
