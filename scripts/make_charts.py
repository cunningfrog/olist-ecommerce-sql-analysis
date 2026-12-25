"""Render the README charts from the query results in results/*.csv.

Usage:  python scripts/make_charts.py
Needs:  pandas, matplotlib (see requirements.txt)
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.colors import LinearSegmentedColormap

ROOT = Path(__file__).resolve().parent.parent
RES, OUT = ROOT / "results", ROOT / "charts"
OUT.mkdir(exist_ok=True)

BLUE, ORANGE = "#257de0", "#f47230"
TEXT, MUTED, GRID = "#191919", "#666666", "#e6e6e6"
SEQ_BLUE = ["#ffffff", "#cce3fd", "#9dc8f7", "#6aabf1", "#338ced", "#2370cd", "#1757ac", "#0e3d7e"]

plt.rcParams.update({
    "font.size": 10, "axes.edgecolor": GRID, "axes.labelcolor": MUTED,
    "xtick.color": MUTED, "ytick.color": MUTED, "text.color": TEXT,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8,
    "axes.axisbelow": True, "figure.dpi": 150, "savefig.bbox": "tight",
    "axes.titleweight": "bold", "axes.titlesize": 12, "axes.titlelocation": "left",
})


def read(name):
    return pd.read_csv(RES / f"{name}.csv")


def monthly_gmv():
    df = read("02_monthly_revenue_trend")
    fig, ax = plt.subplots(figsize=(10, 4.2))
    ax.bar(df["month"], df["gmv_brl"] / 1e3, color=BLUE, width=0.75, label="Monthly GMV")
    ax.plot(df["month"], df["gmv_3m_avg_brl"] / 1e3, color=ORANGE, linewidth=2,
            label="3-month moving average")
    peak = df.loc[df["gmv_brl"].idxmax()]
    ax.annotate(f"Black Friday month\nR$ {peak.gmv_brl/1e6:.2f}M",
                (peak.month, peak.gmv_brl / 1e3), xytext=(0, 8), textcoords="offset points",
                ha="center", fontsize=9, color=TEXT)
    ax.set_ylabel("GMV (R$ thousands)")
    ax.set_title("Monthly GMV grew fast through 2017, then flattened in 2018")
    ax.tick_params(axis="x", rotation=60)
    ax.grid(axis="x", visible=False)
    ax.set_ylim(0, 1350)
    ax.legend(frameon=False, loc="upper left")
    fig.savefig(OUT / "monthly_gmv.png")
    plt.close(fig)


def reviews_vs_delivery():
    df = read("08_late_delivery_vs_reviews")
    fig, ax = plt.subplots(figsize=(9, 4.2))
    bars = ax.bar(df["delivery_vs_promise"], df["avg_review"], color=BLUE, width=0.65)
    for b, score, one in zip(bars, df["avg_review"], df["one_star_pct"]):
        ax.text(b.get_x() + b.get_width() / 2, b.get_height() + 0.06,
                f"{score:.2f}\n{one:.0f}% 1-star", ha="center", fontsize=8.5, color=TEXT)
    ax.set_ylim(0, 5.3)
    ax.set_ylabel("Average review score (1-5)")
    ax.set_title("Reviews collapse once an order arrives after the promised date")
    ax.tick_params(axis="x", rotation=20)
    ax.grid(axis="x", visible=False)
    fig.savefig(OUT / "reviews_vs_delivery.png")
    plt.close(fig)


def cohort_heatmap():
    df = read("04_cohort_retention").set_index("cohort")
    mat = df[[f"m{i}_pct" for i in range(1, 7)]]
    fig, ax = plt.subplots(figsize=(7.5, 7))
    cmap = LinearSegmentedColormap.from_list("seq_blue", SEQ_BLUE)
    cmap.set_bad("#f5f5f5")
    im = ax.imshow(mat.values, cmap=cmap, vmin=0, vmax=0.8, aspect="auto")
    for (r, c), v in pd.DataFrame(mat.values).stack().items():
        if pd.isna(v):
            continue
        ax.text(c, r, f"{v:.2f}", ha="center", va="center", fontsize=8,
                color="white" if v > 0.5 else TEXT)
    ax.set_xticks(range(6), [f"Month {i}" for i in range(1, 7)])
    ax.set_yticks(range(len(mat)), [f"{c}  (n={n:,})" for c, n in zip(mat.index, df["cohort_size"])])
    ax.grid(False)
    for s in ax.spines.values():
        s.set_visible(False)
    ax.set_title("Under 1% of any cohort buys again in a later month")
    cb = fig.colorbar(im, ax=ax, fraction=0.04, pad=0.02)
    cb.set_label("% of cohort ordering again")
    cb.outline.set_visible(False)
    fig.savefig(OUT / "cohort_retention.png")
    plt.close(fig)


def category_pareto():
    df = read("03_category_pareto").head(15).iloc[::-1]
    fig, ax = plt.subplots(figsize=(8.5, 5.5))
    ax.barh(df["category"], df["share_pct"], color=BLUE, height=0.7)
    for y, (share, cum) in enumerate(zip(df["share_pct"], df["cumulative_pct"])):
        ax.text(share + 0.15, y, f"{share:.1f}%  (cum. {cum:.0f}%)", va="center", fontsize=8.5)
    ax.set_xlim(0, 12.5)
    ax.set_xlabel("Share of product revenue (%)")
    ax.set_title("15 of 73 product categories bring in three quarters of revenue")
    ax.grid(axis="y", visible=False)
    fig.savefig(OUT / "category_pareto.png")
    plt.close(fig)


def delivery_by_state():
    df = read("07_delivery_by_state").iloc[::-1]
    fig, ax = plt.subplots(figsize=(8, 5.5))
    ax.barh(df["customer_state"], df["avg_delivery_days"], color=BLUE, height=0.7)
    for y, (d, late, fr) in enumerate(zip(df["avg_delivery_days"], df["late_pct"], df["freight_pct_of_price"])):
        ax.text(d + 0.3, y, f"{d:.1f} d · {late:.0f}% late · freight {fr:.0f}% of price",
                va="center", fontsize=8)
    ax.set_xlim(0, 37)
    ax.set_xlabel("Average days from purchase to delivery")
    ax.set_title("Customers in the North and Northeast wait 2-3x longer than in SP")
    ax.grid(axis="y", visible=False)
    fig.savefig(OUT / "delivery_by_state.png")
    plt.close(fig)


if __name__ == "__main__":
    for fn in (monthly_gmv, reviews_vs_delivery, cohort_heatmap, category_pareto, delivery_by_state):
        fn()
        print("wrote", fn.__name__)
