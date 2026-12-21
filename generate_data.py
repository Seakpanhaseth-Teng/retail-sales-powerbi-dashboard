"""Generate the synthetic retail sales data set (a star schema).

Writes one CSV per table to data/raw/ and loads them into data/retail.db. Fixed seed.

    python generate_data.py

The business scenario (trends and events) is set in src/scenario.py.
"""
import sqlite3
import sys
from datetime import date, timedelta
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parent
RAW, DB = ROOT / "data" / "raw", ROOT / "data" / "retail.db"
sys.path.insert(0, str(ROOT / "src"))
import scenario as pp  # noqa: E402

START, END = date(2023, 1, 1), date(2025, 12, 31)
SAMPLE = 0.77                      # scales receipts per day to keep the file laptop-sized
rng = np.random.default_rng(20251231)

STORES = [  # name, province, region, type, open date, size, average receipts per day in this sample
    ("Toul Kork", "Phnom Penh", "Phnom Penh", "Flagship", "2018-05-12", 420, 7.6),
    ("BKK1", "Phnom Penh", "Phnom Penh", "Flagship", "2017-11-03", 380, 7.9),
    ("Sen Sok", "Phnom Penh", "Phnom Penh", "Standard", "2019-03-22", 260, 5.6),
    ("Chbar Ampov", "Phnom Penh", "Phnom Penh", "Standard", "2020-08-15", 240, 4.8),
    ("Toul Tompoung", "Phnom Penh", "Phnom Penh", "Express", "2019-10-01", 140, 4.6),
    ("Chroy Changvar", "Phnom Penh", "Phnom Penh", "Standard", "2021-06-19", 250, 4.4),
    ("Mean Chey", "Phnom Penh", "Phnom Penh", "Express", "2021-02-27", 130, 4.0),
    ("Dangkao", "Phnom Penh", "Phnom Penh", "Standard", "2023-08-05", 230, 4.9),
    ("Siem Reap Central", "Siem Reap", "Siem Reap", "Flagship", "2018-09-14", 350, 6.1),
    ("Siem Reap Airport Road", "Siem Reap", "Siem Reap", "Standard", "2020-01-18", 220, 4.2),
    ("Siem Reap Wat Bo", "Siem Reap", "Siem Reap", "Express", "2021-11-06", 120, 3.5),
    ("Battambang Market", "Battambang", "Northwest", "Standard", "2019-07-27", 260, 5.5),
    ("Battambang East", "Battambang", "Northwest", "Express", "2024-07-06", 130, 3.9),
    ("Serei Saophoan", "Banteay Meanchey", "Northwest", "Standard", "2021-04-03", 210, 3.6),
    ("Sihanoukville Ochheuteal", "Preah Sihanouk", "Coast", "Standard", "2019-12-07", 240, 4.5),
    ("Sihanoukville Port", "Preah Sihanouk", "Coast", "Express", "2022-03-12", 130, 3.2),
    ("Kampot Riverside", "Kampot", "Coast", "Express", "2024-03-02", 140, 3.8),
    ("Kampong Cham", "Kampong Cham", "Southeast", "Standard", "2020-10-10", 230, 4.1),
    ("Ta Khmau", "Kandal", "Southeast", "Standard", "2021-08-21", 240, 4.5),
    ("Takeo", "Takeo", "Southeast", "Express", "2025-02-08", 140, 3.9),
]
BRANDS = ["Romdoul", "Sovanna", "Mealea", "Kiri", "Phka", "Everyday"]          # invented names
ITEMS = {  # category: item and 2023 price in USD
    "Beverages": [("Water 500ml", .25), ("Water 1.5L", .5), ("Cola 330ml", .6), ("Orange soda 330ml", .6),
                  ("Iced tea 500ml", .75), ("Energy drink 250ml", .65), ("Iced coffee 240ml", .8), ("Coconut water", 1)],
    "Snacks": [("Potato chips", .9), ("Shrimp crackers", .5), ("Chocolate bar", .85), ("Dried mango", 1.8),
               ("Peanuts 100g", .7), ("Seaweed snack", .8), ("Biscuits", .95), ("Chewing gum", .4)],
    "Dry food": [("Instant noodles", .35), ("Cup noodles", .7), ("Canned fish", 1.1), ("Cereal 300g", 3.2),
                 ("Instant porridge", .5), ("Rice noodles 400g", 1)],
    "Ready-to-eat": [("Steamed bun", .9), ("Fried rice box", 2.2), ("Sandwich", 1.75), ("Grilled sausage", 1),
                     ("Boiled corn", .75), ("Rice with chicken", 2.5)],
    "Dairy and chilled": [("Fresh milk 1L", 2.3), ("Yogurt cup", .65), ("Drinking yogurt", .7), ("Cheese slices", 2.6),
                          ("Tofu pack", .9)],
    "Personal care": [("Shampoo 180ml", 2.4), ("Toothpaste", 1.6), ("Soap bar", .7), ("Face wash", 3.1),
                      ("Deodorant", 2.5), ("Sanitary pads", 1.8)],
    "Household": [("Dish soap", 1.3), ("Laundry powder 800g", 2.4), ("Tissue roll pack", 1.9), ("Trash bags", 1.5),
                  ("Mosquito spray", 2.8)],
    "Alcohol": [("Beer can 330ml", .75), ("Beer bottle 640ml", 1.5), ("Rice wine 500ml", 2.5), ("Fruit cider", 1.4)],
    "Phone cards": [("Phone card USD 1", 1), ("Phone card USD 2", 2), ("Phone card USD 5", 5)],
    "Rice and cooking": [("Jasmine rice 2kg", 2.9), ("Cooking oil 1L", 2.2), ("Fish sauce 700ml", 1.2),
                         ("Soy sauce 500ml", 1.1), ("Palm sugar 500g", 1.5)],
}
HOLIDAYS = {
    "Khmer New Year": [("2023-04-14", 3), ("2024-04-13", 4), ("2025-04-14", 3)],
    "Pchum Ben": [("2023-10-13", 3), ("2024-10-01", 3), ("2025-09-21", 3)],
    "Water Festival": [("2023-11-26", 3), ("2024-11-14", 3), ("2025-11-04", 3)],
}


def make_dates():
    df = pd.DataFrame({"d": pd.date_range(START, END)})
    name, season = {}, {}
    for holiday, spans in HOLIDAYS.items():
        for first, n in spans:
            first = pd.Timestamp(first)
            for k in range(-7, n):
                season[first + pd.Timedelta(days=k)] = holiday
                if k >= 0:
                    name[first + pd.Timedelta(days=k)] = holiday
    x = df.d.dt
    return pd.DataFrame({
        "date": x.strftime("%Y-%m-%d"), "year": x.year, "quarter": "Q" + x.quarter.astype(str), "month_no": x.month,
        "month_name": x.strftime("%b"), "year_month": x.strftime("%Y-%m"), "day_of_week": x.strftime("%a"),
        "is_weekend": x.strftime("%a").isin(["Sat", "Sun"]).astype(int), "holiday_name": df.d.map(name), "holiday_season": df.d.map(season)})


def make_products():
    rows = []
    for category, items in ITEMS.items():
        margin = pp.CATEGORIES[category][2]
        for item, price in items:
            brands = ["Telecom"] if category == "Phone cards" else rng.choice(BRANDS, 2, replace=False)
            for brand in brands:
                p = price if category == "Phone cards" else round(price * rng.uniform(0.88, 1.15), 2)
                label = item if category == "Phone cards" else f"{brand} {item}"
                rows.append((len(rows) + 1, label, category, brand, p, round(p * (1 - margin) * rng.uniform(.97, 1.03), 4)))
    return pd.DataFrame(rows, columns=["product_id", "product_name", "category", "brand", "list_price", "unit_cost"])


def make_customers(n=5200):
    size = np.array([s[6] for s in STORES])
    home = np.sort(rng.choice(len(STORES), n, p=size / size.sum())) + 1
    opened = np.array([max(date.fromisoformat(s[4]), date(2022, 1, 1)).toordinal() for s in STORES])[home - 1]
    joined = (opened + rng.random(n) * (END.toordinal() - 20 - opened)).astype(int)
    df = pd.DataFrame({"member_type": "Loyalty", "gender": rng.choice(["F", "M"], n, p=[.62, .38]),
                       "age_band": rng.choice(["18-24", "25-34", "35-44", "45-54", "55+"], n, p=[.24, .34, .22, .13, .07]),
                       "join_date": [date.fromordinal(j).isoformat() for j in joined], "home_store_id": home})
    df = df.sort_values("join_date", ignore_index=True)
    df.insert(0, "customer_id", df.index + 1)
    visitor = pd.DataFrame([{"customer_id": 0, "member_type": "Non-member"}])
    out = pd.concat([visitor, df], ignore_index=True)
    out["home_store_id"] = out.home_store_id.astype("Int64")
    return out


def make_sales(dates, products, customers):
    total_days = (END - START).days
    hours = np.arange(6, 23)
    hour_p = np.array([4, 7, 7, 5, 5, 7, 9, 7, 5, 5, 6, 9, 10, 8, 6, 4, 2], float)
    by_cat = [products.index[products.category == c].to_numpy() for c in pp.CATEGORIES]
    popularity = [rng.dirichlet(np.full(len(ix), 7.0)) for ix in by_cat]
    members = {s: (g.customer_id.to_numpy(), g.join_date.to_numpy()) for s, g in customers[1:].groupby("home_store_id")}
    chunks, tid = [], 0
    for day in dates.itertuples():
        d = date.fromisoformat(day.date)
        t = (d - START).days / total_days
        season = day.holiday_season if isinstance(day.holiday_season, str) else None
        holiday = day.holiday_name if isinstance(day.holiday_name, str) else None
        cat_p = pp.category_weights(t * 3, season)
        price_level = (1 + pp.YEARLY_PRICE_RISE) ** (d.year - START.year)
        for sid, (name, _, region, _, opened, _, base) in enumerate(STORES, 1):
            opened = date.fromisoformat(opened)
            if d < opened:
                continue
            out = pp.in_outage(region, d)
            mean = (SAMPLE * base * (1 + pp.LIKE_FOR_LIKE_GROWTH) ** (t * 3) * (1.15 if day.is_weekend else 0.94)
                    * pp.holiday_factor(season, holiday, region) * pp.ramp(name, opened, d)
                    * (pp.OUTAGE_FOOTFALL if out else 1))
            n = rng.poisson(mean)
            if not n:
                continue
            ids, joined = members[sid]
            ids = ids[: np.searchsorted(joined, day.date)]
            a, b = pp.LOYALTY_SHARE
            is_member = (rng.random(n) < a + (b - a) * t) & (len(ids) > 0)
            cust = np.where(is_member, rng.choice(ids, n) if len(ids) else 0, 0)
            lines = 1 + rng.poisson(np.where(is_member, pp.EXTRA_LINES["member"], pp.EXTRA_LINES["other"]))
            a, b = pp.KHQR_SHARE
            q = a + (b - a) * t
            pay = rng.choice(["KHQR", "Cash KHR", "Cash USD"], n, p=[q, (1 - q) * .62, (1 - q) * .38])
            hour = rng.choice(hours, n, p=hour_p / hour_p.sum())
            k = np.repeat(np.arange(n), lines)
            cat = rng.choice(len(cat_p), len(k), p=cat_p)
            prod = np.empty(len(k), int)
            for c in np.unique(cat):
                prod[cat == c] = rng.choice(by_cat[c], (cat == c).sum(), p=popularity[c])
            keep = np.ones(len(k), bool)
            if out:
                missing = np.isin(np.array(list(pp.CATEGORIES))[cat], pp.OUTAGE_CATEGORIES)
                keep = ~(missing & (rng.random(len(k)) < pp.OUTAGE_MISSING))
            qty = 1 + rng.binomial(3, 0.16, len(k))
            share, size = pp.discount_policy(name)
            disc = np.where(rng.random(len(k)) < share, size, 0.0)
            chunks.append(pd.DataFrame({"transaction_id": tid + 1 + k, "date": day.date, "hour": hour[k], "store_id": sid,
                                        "row": prod, "customer_id": cust[k], "payment_method": pay[k], "quantity": qty,
                                        "level": price_level, "disc": disc})[keep])
            tid += n
    s = pd.concat(chunks, ignore_index=True)
    back = s.sample(frac=0.006, random_state=7).copy()                # returns: their own receipt, negative quantity
    back["quantity"] *= -1
    back["transaction_id"] = np.arange(tid + 1, tid + 1 + len(back))
    s = pd.concat([s, back]).sort_values(["date", "transaction_id"], kind="stable", ignore_index=True)
    phone = products.category.to_numpy()[s.row] == "Phone cards"
    level, disc = np.where(phone, 1.0, s.level), np.where(phone, 0.0, s.disc)   # phone cards sell at face value
    s["product_id"] = products.product_id.to_numpy()[s.row]
    s["unit_price"] = (products.list_price.to_numpy()[s.row] * level).round(2)
    s["discount_usd"] = (s.quantity * s.unit_price * disc).round(2)
    s["net_sales_usd"] = (s.quantity * s.unit_price - s.discount_usd).round(2)
    s["cost_usd"] = (s.quantity * products.unit_cost.to_numpy()[s.row] * level).round(4)
    s.insert(0, "sale_line_id", np.arange(1, len(s) + 1))
    return s[["sale_line_id", "transaction_id", "date", "hour", "store_id", "product_id", "customer_id",
              "payment_method", "quantity", "unit_price", "discount_usd", "net_sales_usd", "cost_usd"]]


def main():
    dates, products, customers = make_dates(), make_products(), make_customers()
    stores = pd.DataFrame([(i, *s[:6]) for i, s in enumerate(STORES, 1)],
                          columns=["store_id", "store_name", "province", "region", "store_type", "open_date", "size_sqm"])
    tables = {"dim_date": dates, "dim_product": products, "dim_store": stores, "dim_customer": customers,
              "fact_sales": make_sales(dates, products, customers)}
    RAW.mkdir(parents=True, exist_ok=True)
    DB.unlink(missing_ok=True)
    con = sqlite3.connect(DB)
    con.executescript((ROOT / "sql" / "schema.sql").read_text(encoding="utf-8"))
    for name, df in tables.items():
        df.to_csv(RAW / f"{name}.csv", index=False)
        pd.read_csv(RAW / f"{name}.csv", low_memory=False).to_sql(name, con, if_exists="append", index=False)
        print(f"{name:<14}{len(df):>9,} rows")
    problems = con.execute("PRAGMA foreign_key_check").fetchall()
    con.commit()
    con.close()
    if problems:
        raise SystemExit(f"Foreign key problems: {problems[:5]}")
    print(f"\nDatabase: {DB.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
