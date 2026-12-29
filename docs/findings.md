# Findings

Period: 1 to 16 August 2025. Ticketing data covers 1 to 10 August only. Values are in Australian dollars. Queries are in [06_executive_questions.sql](../sql/06_executive_questions.sql).

## EQ-01. What is our booking value by carrier, alliance and model?

Gross value is $352,600 from 54 bookings. Net value is $316,000 from 49.

| Carrier | Gross | Net | Reduction |
|---|---|---|---|
| Pacific States Airlines | $93,600 | $80,100 | 14.4% |
| Kiwi Pacific Airlines | $83,400 | $73,000 | 12.5% |
| Southern Cross Airways | $71,400 | $65,500 | 8.3% |
| Lion City Airways | $71,700 | $64,900 | 9.5% |
| Boomerang Air | $32,500 | $32,500 | 0.0% |

**Recommendation:** use net value in commission negotiations. Pacific States is overstated the most, by $13,500.

## EQ-02. Which routes and sectors generate the most value?

| Sector | Net value | Routes | Average net per route |
|---|---|---|---|
| Long Haul | $181,600 | 6 | $30,267 |
| Tasman | $101,900 | 3 | $33,967 |
| Domestic | $32,500 | 1 | $32,500 |

Long Haul has the largest total because it has the most routes. Tasman has the highest average, but one route, AKL-MEL ($40,700), drives it. Value is spread out: it takes 8 of 10 routes to reach 80% of net value.

**Recommendation:** review AKL-MEL first, and check margin and more months of data before investing.

## EQ-03. What share of the schedule converts to bookings?

62.5% of the full schedule (10 of 16 flights), or 100% of flights inside the ticketing extract (10 of 10). The six flights without bookings all depart from 11 to 16 August, after the extract stops.

**Recommendation:** do not report this as weak sales. Ask for a ticketing extract that covers the full schedule.

## EQ-04. Who are our highest value customers?

Customer 221 leads on net value with $18,900. Customer 202 leads on gross value with $26,900, but falls to rank 11 with $13,400 after two duplicates are removed.

**Recommendation:** rank customers on net value only.

## EQ-05. Does frequent flyer tier predict spend?

Not reliably. Net value per booking does not rise at every step.

| Tier | Customers | Net per booking | Lowest to highest customer |
|---|---|---|---|
| No Status | 7 | $5,964 | $9,700 to $15,000 |
| Silver | 7 | $6,500 | $10,400 to $17,000 |
| Gold | 7 | $6,336 | $11,000 to $14,300 |
| Platinum | 4 | $7,543 | $2,900 to $18,900 |

Platinum is highest on average, but it has four customers and the widest range.

**Recommendation:** do not base offers on tier alone until there is more data.

## EQ-06. How many duplicate bookings are there, and what are they worth?

Five duplicates across four customers, worth $36,600 or 10.38% of gross value. Each pair has two different prices, so these look like repeat purchases and not copied records.

**Recommendation:** add a check at the point of sale for the same passenger on the same flight.

## EQ-07. What is the true flight time, and which records can we trust?

Without timezone correction, 13 of 16 flights have the wrong duration, by up to 19 hours. The errors go in both directions and mostly cancel out, so the total is only 2.02% too high (100.92 against 98.92 hours).

After correction, 4 flights are plausible, 4 are too fast, 5 are too slow and 3 have a negative duration.

**Recommendation:** ask the supplier to add a UTC offset to the feed and to correct flights 105, 109 and 113. Until then, report flight time only for flights 101, 106, 111 and 116.

## EQ-08. Can we build route yield analysis?

No. Two tests show that the price does not behave like a fare:

- Its correlation with distance is -0.22, so longer flights do not cost more.
- A low cost carrier on a 706 km sector averages $6,500. Full service carriers on sectors up to 14,101 km average $6,533.

**Recommendation:** do not build the model. It would first need fare basis, cabin, booking date and a data dictionary from the supplier.

## EQ-09. What does the network look like by station?

| Station | Departures | Arrivals | Outbound net | Inbound net |
|---|---|---|---|---|
| AKL | 3 | 3 | $73,000 | $95,800 |
| LAX | 3 | 3 | $52,600 | $27,500 |
| MEL | 3 | 5 | $56,400 | $73,200 |
| SIN | 3 | 2 | $64,900 | $59,600 |
| SYD | 4 | 3 | $69,100 | $59,900 |

Auckland and Melbourne receive more value than they send. The other three send more than they receive. Flight counts cover the full schedule, while values cover 1 to 10 August.

**Recommendation:** report both directions for every station. An origin-only view misses this pattern.
