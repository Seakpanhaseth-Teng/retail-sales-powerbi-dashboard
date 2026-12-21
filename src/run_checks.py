"""Automated checks: the SQL queries against the data and the scenario patterns.

    python src/run_checks.py [--show]
"""
import sys

import pandas as pd

import scenario as pp
from sql_runner import PROJECT, connect, run_all, titles

failures = 0


def check(name, ok, detail=""):
    global failures
    failures += not ok
    print(f"[{'PASS' if ok else 'FAIL'}] {name}" + (f"  ({detail})" if detail else ""))


def main():
    r = run_all(connect())
    if "--show" in sys.argv:
        pd.set_option("display.width", 200, "display.max_columns", 30, "display.max_rows", 100)
        for key, title in titles().items():
            print(f"\n=== {key} {title}\n{r[key].to_string(index=False)}")
    raw = PROJECT / "data" / "raw"
    f = pd.read_csv(raw / "fact_sales.csv", parse_dates=["date"])
    stores = pd.read_csv(raw / "dim_store.csv", parse_dates=["open_date"])
    products = pd.read_csv(raw / "dim_product.csv")

    print("Integrity (recalculated in pandas from the raw files)")
    year = f.groupby(f.date.dt.year).net_sales_usd.sum()
    check("Yearly sales: SQL equals pandas", (year.round().to_numpy() == r["Q01"].sales_usd.to_numpy()).all())
    kept = f[f.store_id.isin(stores.store_id[stores.open_date <= "2024-01-01"])]
    lfl = kept.groupby(kept.date.dt.year).net_sales_usd.sum()
    check("Like-for-like: SQL equals pandas", round(100 * (lfl[2025] / lfl[2024] - 1), 1) == r["Q07"].like_for_like_pct.iloc[1])
    check("No sale before a store opened", (f.date >= f.store_id.map(stores.set_index("store_id").open_date)).all())
    check("Categories add up to the total", abs(r["Q04"].sales_2025.sum() - year[2025]) < 10)

    print("\nScenario patterns")
    q = r["Q13"].set_index("month_2025").loc[6:8]
    check("Q13 region with the drop", q.mean().idxmin() == pp.OUTAGE_REGION.lower().replace(" ", "_"), f"{q.siem_reap.mean():.0f}%")
    check("Q15 the missing categories are the three worst", set(r["Q15a"].category[:3]) == set(pp.OUTAGE_CATEGORIES))
    check("Q07 like-for-like is well below total growth", (r["Q07"].total_growth_pct - r["Q07"].like_for_like_pct > 4).all())
    q = r["Q06"].set_index("store_name")
    check("Q06 discount store: top 5 sales, lowest margin", q.sales_rank[pp.DISCOUNT_STORE] <= 5 and q.margin_pct.idxmin() == pp.DISCOUNT_STORE)
    q = r["Q08"].set_index("store_name").months_10_12
    check("Q08 one new store does not ramp up", q.idxmin() == pp.SLOW_STORE and q.drop(pp.SLOW_STORE).min() > 75)
    q = r["Q04"].set_index("category").change_2y_pct
    check("Q04 fastest growth and decline", q.idxmax() == "Ready-to-eat" and q.idxmin() == "Phone cards")
    q = r["Q10"].pivot(index="year", columns="member_type", values="atv_usd")
    check("Q10 members spend more per receipt", (q.Loyalty > 1.25 * q["Non-member"]).all())
    q = r["Q12a"][r["Q12a"].phase == "on holiday"].set_index(["area", "season"]).vs_normal_pct
    check("Q12a holiday moves sales to the provinces", (q["Phnom Penh"] < -25).all() and (q["Provinces"] > 25).all())
    check("Q12b holiday shift between months", r["Q12b"].yoy_pct[0] > r["Q12b"].yoy_pct[1] + 8)
    khqr = (f.payment_method == "KHQR").groupby(f.date.dt.year).mean()
    check("Digital payments grow", khqr[2025] > 1.5 * khqr[2023], f"{khqr[2023]:.0%} to {khqr[2025]:.0%} of rows")
    print(f"\n{'All checks passed.' if not failures else f'{failures} check(s) failed.'}")
    sys.exit(failures > 0)


if __name__ == "__main__":
    main()
