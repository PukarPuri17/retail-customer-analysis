# Memo: Customer Retention & Revenue Review

**To:** Head of Sales and Marketing, UK online gift retailer
**From:** Pukar Puri, Data Analyst
**Data:** 1.07M transaction lines, December 2009 to December 2011 (UCI Online Retail II)

## Bottom line

Revenue is flat: **+2.2%** year over year. Existing customers are ordering more each time,
but the business is finding far fewer new customers and depends on a small group of loyal
buyers. The fastest wins are winning back lapsed repeat customers and putting more into
acquisition before the September–November peak.

## What the data shows

| Finding | Number |
|---|---|
| Revenue, Year 2 (Dec 2010–Nov 2011) vs Year 1 | £9.43M vs £9.23M, **+2.2%** |
| Orders, same comparison | 18,890 vs 19,633, **−3.8%** |
| Average order value | £498.96 vs £469.95, **+6.2%** |
| First-time buyers, Jan–Nov 2011 vs Jan–Nov 2010 | 1,509 vs 3,288, **−54%** (see caveat) |
| Revenue from the top 20% of customers | **76.7%** |
| "Champions" segment (RFM) | 25% of customers, **70.5%** of revenue |
| "At Risk" segment: bought often, then stopped | **814 customers**, £1.55M lifetime revenue, median 374 days since last order |
| New customers who buy again the next month | about **21%** (about 18% are still buying 12 months later) |
| Sep–Nov share of Year 2 revenue | **37.5%**; November is 1.85× an average month |
| Revenue with no customer ID (guest checkout) | **13.5%**, so it can't be used for retention marketing |

## Recommendations

1. **Win back the 814 At Risk customers.** They averaged five orders before going quiet. A
   targeted email offer to this list is cheap, and success is easy to measure: track how many
   order again within 60 days, against a held-out control group.
2. **Fix acquisition before the next peak.** First-time buyers halved. Review which channels
   brought 2010's new customers, and set a monthly target for new buyers on the KPI dashboard.
3. **Protect the Champions.** With 70% of revenue in one segment, losing a few large accounts
   would hurt badly. Give the top 100 customers an account manager and early access to the
   autumn range.
4. **Plan stock and staff for September–November.** Over a third of the year's revenue
   arrives in those three months, two years running.
5. **Capture customer IDs at checkout.** 13.5% of revenue can't be tied to a customer today.

## Caveats

- Customers who were already buying before December 2009 look "new" when they first appear
  in the data, which inflates 2010's first-time buyer count. The drop is real, but smaller
  than 54%.
- December 2011 contains only 9 days and is excluded from trend and retention figures.
- Orders cancelled in full (5,990 lines, £546K) are removed from sales. Partial returns
  (£170K, 0.9% of revenue) are reported separately.

Method, SQL and tests: see [README](README.md).
