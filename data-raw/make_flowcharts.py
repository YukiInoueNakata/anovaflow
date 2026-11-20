# /// script
# requires-python = ">=3.10"
# ///
"""説明書の「結果を読む順番」のフローチャートを SVG で作る．

使い方（パッケージのフォルダで）: uv run data-raw/make_flowcharts.py
出力: vignettes/articles/flow/<ページ名>.svg

サイト（pkgdown）と原稿ビューア（md の写しを読む．CSS は効かない）の両方で同じ形に見えるよう，
図を画像にする．外部のフォントやスクリプトは使わない．背景は白で塗る（ビューアの暗い画面でも読める）．

箱の種類: start（最初の問い．黄）・q（判断．六角形）・step（見る結果．青）．
箱の行（lines）は文字列か (文字列, "code")．code は結果の ID で，等幅で出す．
"""
from __future__ import annotations

import pathlib
from xml.sax.saxutils import escape

OUT = pathlib.Path("vignettes/articles/flow")

FONT = "'Yu Gothic UI','Hiragino Sans','Noto Sans JP','Meiryo',sans-serif"
MONO = "Consolas,'Menlo','DejaVu Sans Mono',monospace"
LH = 21          # 行の高さ
PAD = 11         # 箱の上下の余白
ROW_GAP = 46     # 段と段の間（矢印の長さ）
W = 760          # 図の幅

STYLE = {
    "start": dict(fill="#fff8e1", stroke="#d9b54a"),
    "q": dict(fill="#eef3fb", stroke="#3d5a80"),
    "step": dict(fill="#f6f8fb", stroke="#8a9bb3"),
}


def box_h(node):
    return PAD * 2 + LH * len(node["lines"])


def render(spec):
    """spec: dict(rows=[[node, ...], ...], edges=[(from, to, label), ...])．
    node: dict(id, col=("c"|"l"|"r"|"ll"|"lr"|"rl"|"rr"), kind, lines)．"""
    cols = {"c": (W / 2, 560), "l": (W * 0.255, 360), "r": (W * 0.745, 360)}
    pos = {}
    y = 18
    for row in spec["rows"]:
        h = max(box_h(n) for n in row)
        for n in row:
            cx, w = cols[n.get("col", "c")]
            w = n.get("w", w)
            pos[n["id"]] = dict(x=cx - w / 2, y=y, w=w, h=box_h(n), cx=cx, node=n)
        y += h + ROW_GAP
    height = y - ROW_GAP + 18

    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {height:.0f}" width="{W}" height="{height:.0f}" '
           f'role="img" aria-label="{escape(spec["alt"])}">',
           f'<title>{escape(spec["alt"])}</title>',
           '<defs><marker id="ah" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto">'
           '<path d="M0,0 L10,5 L0,10 z" fill="#4a5a70"/></marker></defs>',
           f'<rect x="0" y="0" width="{W}" height="{height:.0f}" rx="10" fill="#ffffff"/>']

    # 矢印（箱より先に描く）
    for a, b, label in spec["edges"]:
        pa, pb = pos[a], pos[b]
        x1, y1 = pa["cx"], pa["y"] + pa["h"]
        x2, y2 = pb["cx"], pb["y"]
        if abs(x1 - x2) < 1:
            out.append(f'<path d="M{x1:.1f},{y1:.1f} L{x2:.1f},{y2 - 2:.1f}" stroke="#4a5a70" stroke-width="1.6" fill="none" marker-end="url(#ah)"/>')
            if label:
                out.append(f'<text x="{x1 + 8:.1f}" y="{(y1 + y2) / 2 + 5:.1f}" font-family="{FONT}" font-size="14" fill="#333">{escape(label)}</text>')
        else:
            ym = y1 + (y2 - y1) * 0.45
            out.append(f'<path d="M{x1:.1f},{y1:.1f} L{x1:.1f},{ym:.1f} L{x2:.1f},{ym:.1f} L{x2:.1f},{y2 - 2:.1f}" '
                       f'stroke="#4a5a70" stroke-width="1.6" fill="none" marker-end="url(#ah)"/>')
            if label:
                yes = not label.startswith("有意でない") and "でない" not in label
                bg, fg = ("#dbeedd", "#1d5a2a") if yes else ("#e6e6e6", "#333")
                tw = 15 * len(label) + 14
                lx = (x1 + x2) / 2 - tw / 2
                out.append(f'<rect x="{lx:.1f}" y="{ym - 12:.1f}" width="{tw:.0f}" height="24" rx="5" fill="{bg}"/>')
                out.append(f'<text x="{(x1 + x2) / 2:.1f}" y="{ym + 5:.1f}" text-anchor="middle" font-family="{FONT}" '
                           f'font-size="14" font-weight="bold" fill="{fg}">{escape(label)}</text>')

    for p in pos.values():
        n = p["node"]
        st = STYLE[n["kind"]]
        x, y0, w, h = p["x"], p["y"], p["w"], p["h"]
        if n["kind"] == "q":
            k = 16
            pts = f"{x + k},{y0} {x + w - k},{y0} {x + w},{y0 + h / 2} {x + w - k},{y0 + h} {x + k},{y0 + h} {x},{y0 + h / 2}"
            out.append(f'<polygon points="{pts}" fill="{st["fill"]}" stroke="{st["stroke"]}" stroke-width="1.8"/>')
        else:
            out.append(f'<rect x="{x:.1f}" y="{y0:.1f}" width="{w:.0f}" height="{h:.0f}" rx="7" fill="{st["fill"]}" '
                       f'stroke="{st["stroke"]}" stroke-width="1.4"/>')
        for i, ln in enumerate(n["lines"]):
            txt, kind = (ln, "") if isinstance(ln, str) else ln
            ty = y0 + PAD + LH * i + 15
            if kind == "code":
                out.append(f'<text x="{p["cx"]:.1f}" y="{ty:.1f}" text-anchor="middle" font-family="{MONO}" font-size="13.5" '
                           f'fill="#1f3b63">{escape(txt)}</text>')
            elif i == 0:
                out.append(f'<text x="{p["cx"]:.1f}" y="{ty:.1f}" text-anchor="middle" font-family="{FONT}" font-size="15.5" '
                           f'font-weight="bold" fill="#1a1a1a">{escape(txt)}</text>')
            else:
                out.append(f'<text x="{p["cx"]:.1f}" y="{ty:.1f}" text-anchor="middle" font-family="{FONT}" font-size="13.5" '
                           f'fill="#444">{escape(txt)}</text>')
    out.append("</svg>")
    return "\n".join(out) + "\n"


C = "code"

SPECS = {
    "design-2m": dict(
        alt="2 要因の混合計画の結果を読む順番．何を確かめたかったかを決め，交互作用が有意なら単純主効果から多重比較へ，有意でなければ主効果から多重比較へ進む．",
        rows=[
            [dict(id="s", kind="start", lines=["0. 何を確かめたかったか", "例: 訓練群だけ得点が伸びたか → 交互作用を見る"])],
            [dict(id="q", kind="q", w=420, lines=["1. 交互作用は有意か", ("anova/group:time", C)])],
            [dict(id="l2", col="l", kind="step", lines=["2. 単純主効果", "群ごとの時期の効果",
                                                        ("simple/time@group=control", C), ("simple/time@group=training", C),
                                                        "時期ごとの群の差", ("simple/group@time=pre など", C)]),
             dict(id="r2", col="r", kind="step", lines=["2. 主効果", "もう一方の要因をならした効果",
                                                        ("anova/group", C), ("anova/time", C)])],
            [dict(id="l3", col="l", kind="step", lines=["3. 多重比較", "有意な単純主効果で，水準が 3 つ以上",
                                                        ("mc/time@group=training", C)]),
             dict(id="r3", col="r", kind="step", lines=["3. 多重比較", "有意な主効果で，水準が 3 つ以上",
                                                        ("mc/time", C)])],
        ],
        edges=[("s", "q", None), ("q", "l2", "有意"), ("q", "r2", "有意でない"), ("l2", "l3", None), ("r2", "r3", None)],
    ),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in SPECS.items():
        f = OUT / f"{name}.svg"
        f.write_text(render(spec), encoding="utf-8", newline="\n")
        print("wrote", f)


if __name__ == "__main__":
    main()
