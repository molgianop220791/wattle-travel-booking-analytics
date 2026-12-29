# Business rules

| No. | Rule | Where it is applied |
|---|---|---|
| 1 | Source times are local to each station. Convert both to UTC before calculating flight duration (block hours). | `stg.Flight` |
| 2 | Compare block hours with the accepted range for the route. Zero or less is IMPOSSIBLE, below the range is TOO FAST, above it is TOO SLOW, otherwise PLAUSIBLE. Average only plausible flights. | `rpt.dim_Flight` |
| 3 | A flight belongs to its local departure date. | `stg.Flight` |
| 4 | Tickets with the same passenger and flight are duplicates. Keep the lowest ticket ID and flag the rest. | `stg.Ticket`, `rpt.fact_Booking` |
| 5 | Label every value as gross (all tickets) or net (without duplicates). | `rpt.fact_Booking` |
| 6 | Keep flights without tickets and report them as "Not In Ticketing Extract", not as zero sales. State the denominator of every conversion rate. | `rpt.dim_Flight` |
| 7 | The text `None` in frequent flyer status means no status. | `stg.Passenger`, `rpt.dim_Passenger` |
| 8 | Calculate passenger age on the departure date. | `rpt.fact_Booking` |
| 9 | Do not call the price a fare and do not publish value per kilometre. The data does not support it. | `06_executive_questions.sql`, EQ-08 |

Rule 4 is an assumption. The two tickets in each pair have different prices, so the business should confirm which one is valid.
