# data-raw

ANOVA君（anovakun 4.9.0）を手元で実行し，照合テストの参照の数値を作るスクリプトの置き場です．パッケージのビルドには含めません（`.Rbuildignore`）．

- ANOVA君のファイルはリポジトリに入れません．実行には，手元の `legacy/anovakun_490.txt`（MD5 `b68a3e9219ef7c71a80b14cb7b03173a`）が要ります．スクリプトは最初にこの値を確かめ，違えば止まります．
- 出力は数値だけで，`tests/testthat/fixtures/` に書き出します．テストはこの数値と比べるので，ANOVA君が無くても動きます．
- 乱数の種を固定しているので，作り直しても同じデータになります．
- 実行はパッケージの根で `Rscript data-raw/<スクリプト>` とします．

| スクリプト | 出力 | 中身 |
|---|---|---|
| `make_ref_anovakun.R` | `ref_anovakun.rds` | 11 の計画の分散分析表，球面性の表（Mendoza・Mauchly），GG・HF で補正した表，タイプ II の表，測定した要因を指定した一般化 η² の表 |
| `make_ref_anovakun_mc.R` | `ref_anovakun_mc.rds` | 主効果の多重比較（5 計画 × Shaffer・Holm・Welch 型） |
| `make_ref_anovakun_simple.R` | `ref_anovakun_simple.rds` | 単純主効果とその中の多重比較（8 計画．通常・Welch 型・GG・HF） |
| `make_ref_anovakun_cin.R` | `ref_anovakun_cin.rds` | エラーバーの cin・cind（2 計画） |
