"""Settings and rules that create the business scenario."""
from datetime import date

import numpy as np

# Category: (share of lines in January 2023, yearly growth of that share, gross margin)
CATEGORIES = {
    "Beverages": (0.23, 0.02, 0.26), "Snacks": (0.18, 0.02, 0.28), "Dry food": (0.12, 0.00, 0.20),
    "Ready-to-eat": (0.06, 0.38, 0.38), "Dairy and chilled": (0.10, 0.03, 0.24),
    "Personal care": (0.09, 0.00, 0.30), "Household": (0.07, 0.00, 0.27), "Alcohol": (0.07, 0.00, 0.18),
    "Phone cards": (0.05, -0.42, 0.05), "Rice and cooking": (0.05, 0.00, 0.14),
}
YEARLY_PRICE_RISE = 0.03
LIKE_FOR_LIKE_GROWTH = 0.045

# Chilled supply failure in one region: products missing, not customers leaving.
OUTAGE_REGION = "Siem Reap"
OUTAGE = (date(2025, 5, 12), date(2025, 8, 31))
OUTAGE_CATEGORIES = ("Beverages", "Dairy and chilled", "Ready-to-eat")    # everything kept cold
OUTAGE_MISSING = 0.93
OUTAGE_FOOTFALL = 0.88

SLOW_STORE = "Kampot Riverside"                 # new store that never ramps up
DISCOUNT_STORE = "Battambang Market"            # high sales bought with heavy discounts
DISCOUNT_NORMAL = (0.12, 0.10)                  # share of lines discounted, size of discount
DISCOUNT_HEAVY = (0.48, 0.20)

LOYALTY_SHARE = (0.22, 0.44)                    # share of transactions: start, end
EXTRA_LINES = {"member": 1.95, "other": 1.15}   # average lines per basket, beyond the first
KHQR_SHARE = (0.18, 0.62)                       # digital payment share: start, end

RUN_UP = {"Khmer New Year": 1.55, "Pchum Ben": 1.35, "Water Festival": 1.15}
# On the holiday itself people leave Phnom Penh for the provinces.
ON_DAY = {"Phnom Penh": 0.60, "other": 1.50}
HOLIDAY_CATEGORY = {"Beverages": 1.35, "Alcohol": 1.8, "Snacks": 1.15}


def ramp(store, open_date, d):
    months = (d - open_date).days / 30.4
    if open_date < date(2022, 10, 1):
        return 1.0
    if store == SLOW_STORE:
        return 0.42
    return 1 - 0.62 * np.exp(-months / 4.5)


def holiday_factor(season, holiday, region):
    if not season:
        return 1.0
    if holiday:
        return ON_DAY["Phnom Penh"] if region == "Phnom Penh" else ON_DAY["other"]
    return RUN_UP[season]


def in_outage(region, d):
    return region == OUTAGE_REGION and OUTAGE[0] <= d <= OUTAGE[1]


def category_weights(t_years, season):
    w = np.array([s * (1 + g) ** t_years for s, g, _ in CATEGORIES.values()])
    if season:
        w *= [HOLIDAY_CATEGORY.get(c, 1.0) for c in CATEGORIES]
    return w / w.sum()


def discount_policy(store):
    return DISCOUNT_HEAVY if store == DISCOUNT_STORE else DISCOUNT_NORMAL
