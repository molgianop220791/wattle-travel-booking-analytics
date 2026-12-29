/*==============================================================================
  06  The nine executive questions
  Reads the rpt layer only.
  Gross = all ticket rows. Net = duplicates excluded (rules 4 and 5).
  Answers are written up in docs/findings.md.
==============================================================================*/

-- EQ-01. What is our booking value and volume by carrier, alliance and carrier model?
--        One query, four levels: carrier, alliance, model and grand total.
SELECT
    CASE WHEN GROUPING(c.CarrierName)  = 0 THEN 'Carrier'
         WHEN GROUPING(c.Alliance)     = 0 THEN 'Alliance'
         WHEN GROUPING(c.CarrierModel) = 0 THEN 'Carrier model'
         ELSE 'Total' END                                                 AS ReportLevel,
    COALESCE(c.CarrierName, c.Alliance, c.CarrierModel, 'All carriers')   AS GroupName,
    COUNT(*)                                                              AS GrossBookings,
    SUM(b.IsNetBooking)                                                   AS NetBookings,
    SUM(b.BookingValueAUD)                                                AS GrossBookingValueAUD,
    SUM(b.NetBookingValueAUD)                                             AS NetBookingValueAUD,
    SUM(b.NetBookingValueAUD) - SUM(b.BookingValueAUD)                    AS NetVsGrossDifferenceAUD
FROM rpt.fact_BookingEnriched AS b
JOIN rpt.dim_Flight  AS f ON f.FlightKey  = b.FlightKey
JOIN rpt.dim_Carrier AS c ON c.CarrierKey = f.CarrierKey
GROUP BY GROUPING SETS ((c.CarrierName), (c.Alliance), (c.CarrierModel), ())
ORDER BY GROUPING(c.CarrierName), GROUPING(c.Alliance), GROUPING(c.CarrierModel), NetBookingValueAUD DESC
;
GO

-- EQ-02. Which routes and sector types generate the most booking value?
--        The Pareto view of routes is in 07_scenario_analysis.sql.
SELECT
    f.SectorType,
    f.RouteCode,
    COUNT(*)                                                              AS GrossBookings,
    SUM(b.IsNetBooking)                                                   AS NetBookings,
    SUM(b.BookingValueAUD)                                                AS GrossBookingValueAUD,
    SUM(b.NetBookingValueAUD)                                             AS NetBookingValueAUD,
    RANK() OVER (ORDER BY SUM(b.NetBookingValueAUD) DESC)                 AS NetRankOverall,
    RANK() OVER (PARTITION BY f.SectorType
                 ORDER BY SUM(b.NetBookingValueAUD) DESC)                 AS NetRankInSector,
    SUM(SUM(b.NetBookingValueAUD)) OVER (PARTITION BY f.SectorType)       AS SectorNetBookingValueAUD
FROM rpt.fact_BookingEnriched AS b
JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
GROUP BY f.SectorType, f.RouteCode
ORDER BY SectorNetBookingValueAUD DESC, NetRankInSector
;
GO

-- EQ-03. What share of the flights in our schedule feed convert to bookings?
--        Start from dim_Flight: flights without bookings are not in the fact.
--        The ticketing extract stops on 10 Aug 2025, so state both denominators (rule 6).
SELECT
    COUNT(*)                                                              AS FlightsInSchedule,
    SUM(d.IsInTicketingExtract)                                           AS FlightsInsideExtractWindow,
    SUM(x.HasBooking)                                                     AS FlightsWithBookings,
    CAST(100.0 * SUM(x.HasBooking) / COUNT(*) AS decimal(6,2))            AS PctOfFullSchedule,
    CAST(100.0 * SUM(x.HasBooking * d.IsInTicketingExtract)
         / NULLIF(SUM(d.IsInTicketingExtract), 0) AS decimal(6,2))        AS PctOfExtractWindow
FROM rpt.dim_Flight AS f
JOIN rpt.dim_Date   AS d ON d.DateKey = f.DepartureDateKey
CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM rpt.fact_BookingEnriched AS b
                                      WHERE b.FlightKey = f.FlightKey)
                         THEN 1 ELSE 0 END AS HasBooking) AS x
;

-- EQ-03 evidence: which flights have no bookings, and when do they depart?
SELECT
    f.ExtractStatus,
    COUNT(*)                                                              AS Flights,
    MIN(f.DepartureDateLocal)                                             AS FirstDeparture,
    MAX(f.DepartureDateLocal)                                             AS LastDeparture,
    COUNT(DISTINCT f.CarrierKey)                                          AS Carriers
FROM rpt.dim_Flight AS f
GROUP BY f.ExtractStatus
;
GO

-- EQ-04. Who are our highest value customers?
--        Ranked on NET. The gross rank is shown to expose the effect of duplicates.
WITH CustomerValue AS (
    SELECT
        b.PassengerKey,
        SUM(b.IsNetBooking)                                               AS NetBookings,
        SUM(b.BookingValueAUD)                                            AS GrossBookingValueAUD,
        SUM(b.NetBookingValueAUD)                                         AS NetBookingValueAUD,
        RANK() OVER (ORDER BY SUM(b.BookingValueAUD) DESC)                AS GrossRank,
        RANK() OVER (ORDER BY SUM(b.NetBookingValueAUD) DESC)             AS NetRank
    FROM rpt.fact_BookingEnriched AS b
    GROUP BY b.PassengerKey
)
SELECT
    v.NetRank,
    v.GrossRank,
    p.PassengerID,
    p.PassengerName,
    p.FrequentFlyerTier,
    v.NetBookings,
    v.NetBookingValueAUD,
    v.GrossBookingValueAUD
FROM CustomerValue AS v
JOIN rpt.dim_Passenger AS p ON p.PassengerKey = v.PassengerKey
WHERE v.NetRank <= 10 OR v.GrossRank <= 5       -- net top 10, plus anyone who only looked big on gross
ORDER BY v.NetRank, p.PassengerID
;
GO

-- EQ-05. Does frequent flyer tier predict what a customer spends with us?
--        Check the average AND the overlap (min to max per customer). Small sample: 25 customers.
WITH CustomerSpend AS (
    SELECT PassengerKey,
           SUM(IsNetBooking)       AS NetBookings,
           SUM(NetBookingValueAUD) AS NetSpendAUD
    FROM rpt.fact_BookingEnriched
    GROUP BY PassengerKey
)
SELECT
    p.FrequentFlyerTierRank,
    p.FrequentFlyerTier,
    COUNT(*)                                                              AS Customers,
    SUM(s.NetBookings)                                                    AS NetBookings,
    SUM(s.NetSpendAUD)                                                    AS NetBookingValueAUD,
    CAST(SUM(s.NetSpendAUD) / SUM(s.NetBookings) AS decimal(18,2))        AS AvgNetPerBookingAUD,
    CAST(AVG(s.NetSpendAUD) AS decimal(18,2))                             AS AvgNetPerCustomerAUD,
    MIN(s.NetSpendAUD)                                                    AS LowestCustomerAUD,
    MAX(s.NetSpendAUD)                                                    AS HighestCustomerAUD
FROM CustomerSpend AS s
JOIN rpt.dim_Passenger AS p ON p.PassengerKey = s.PassengerKey
GROUP BY p.FrequentFlyerTierRank, p.FrequentFlyerTier
ORDER BY p.FrequentFlyerTierRank
;
GO

-- EQ-06. How many duplicate bookings are we carrying, and what are they worth?
--        a) Headline
SELECT
    COUNT(*)                                                              AS GrossBookings,
    SUM(IsDuplicateBooking)                                               AS DuplicateBookings,
    SUM(BookingValueAUD)                                                  AS GrossBookingValueAUD,
    SUM(CASE WHEN IsDuplicateBooking = 1 THEN BookingValueAUD ELSE 0 END) AS DuplicateValueAUD,
    SUM(NetBookingValueAUD)                                               AS NetBookingValueAUD,
    CAST(100.0 * SUM(CASE WHEN IsDuplicateBooking = 1 THEN BookingValueAUD ELSE 0 END)
         / SUM(BookingValueAUD) AS decimal(6,2))                          AS DuplicatePctOfGrossValue
FROM rpt.fact_BookingEnriched
;

--        b) Detail: each duplicate next to the booking that was kept
SELECT
    p.PassengerID,
    p.PassengerName,
    f.FlightID,
    f.RouteCode,
    kept.TicketID                                                         AS KeptTicketID,
    kept.BookingValueAUD                                                  AS KeptValueAUD,
    dup.TicketID                                                          AS DuplicateTicketID,
    dup.BookingValueAUD                                                   AS DuplicateValueAUD
FROM rpt.fact_BookingEnriched AS dup
JOIN rpt.fact_BookingEnriched AS kept ON kept.PassengerID  = dup.PassengerID
                                     AND kept.FlightID     = dup.FlightID
                                     AND kept.IsNetBooking = 1
JOIN rpt.dim_Passenger AS p ON p.PassengerKey = dup.PassengerKey
JOIN rpt.dim_Flight    AS f ON f.FlightKey    = dup.FlightKey
WHERE dup.IsDuplicateBooking = 1
ORDER BY dup.BookingValueAUD DESC
;
GO

-- EQ-07. What is the true block time of each sector, and which schedule records can we trust?
--        a) Row level: block time uses UTC on both ends (rule 1)
SELECT
    f.FlightID,
    f.RouteCode,
    f.SectorType,
    f.NaiveElapsedHours,
    f.BlockHours,
    f.BlockHours - f.NaiveElapsedHours                                    AS CorrectionHours,
    f.MinAcceptableBlockHours,
    f.MaxAcceptableBlockHours,
    f.ScheduleVerdict
FROM rpt.dim_Flight AS f
ORDER BY f.IsPlausibleSchedule DESC, f.ScheduleVerdict, f.FlightID
;

--        b) Why the total hides the problem: small variance, many wrong rows
SELECT
    COUNT(*)                                                              AS Flights,
    SUM(CASE WHEN NaiveElapsedHours <> BlockHours THEN 1 ELSE 0 END)      AS FlightsWithWrongNaiveTime,
    SUM(NaiveElapsedHours)                                                AS TotalNaiveHours,
    SUM(BlockHours)                                                       AS TotalBlockHours,
    CAST(100.0 * (SUM(NaiveElapsedHours) - SUM(BlockHours))
         / SUM(BlockHours) AS decimal(6,2))                               AS TotalVariancePct
FROM rpt.dim_Flight
;

--        c) Trust by sector type. The average uses plausible records only (rule 2).
SELECT
    SectorType,
    COUNT(*)                                                              AS Flights,
    SUM(IsPlausibleSchedule)                                              AS Plausible,
    SUM(CASE WHEN ScheduleVerdict = 'TOO FAST'   THEN 1 ELSE 0 END)       AS TooFast,
    SUM(CASE WHEN ScheduleVerdict = 'TOO SLOW'   THEN 1 ELSE 0 END)       AS TooSlow,
    SUM(CASE WHEN ScheduleVerdict = 'IMPOSSIBLE' THEN 1 ELSE 0 END)       AS Impossible,
    MIN(BlockHours)                                                       AS LowestBlockHours,
    CAST(AVG(CASE WHEN IsPlausibleSchedule = 1 THEN BlockHours END) AS decimal(8,2)) AS AvgPlausibleBlockHours
FROM rpt.dim_Flight
GROUP BY SectorType
ORDER BY SectorType
;
GO

-- EQ-08. Can we build route yield analysis on booking value per kilometre?
--        Answer: no. These are tests of the data, not a yield metric (rule 9).
--        a) Does value rise with distance? Pearson r = covariance / (stdev x * stdev y)
WITH Pairs AS (
    SELECT
        CAST(b.BookingValueAUD AS float)                                  AS ValueAUD,
        CAST(f.DistanceKm AS float)                                       AS Km,
        AVG(CAST(b.BookingValueAUD AS float)) OVER ()                     AS MeanValue,
        AVG(CAST(f.DistanceKm AS float)) OVER ()                          AS MeanKm
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
)
SELECT
    COUNT(*)                                                              AS GrossBookings,
    CAST(SUM((ValueAUD - MeanValue) * (Km - MeanKm))
         / NULLIF(SQRT(SUM(SQUARE(ValueAUD - MeanValue)) * SUM(SQUARE(Km - MeanKm))), 0)
         AS decimal(8,4))                                                 AS CorrelationValueVsDistance
FROM Pairs
;

--        b) Do short low cost sectors have lower booking values than long full service ones?
SELECT
    f.SectorType,
    c.CarrierModel,
    COUNT(*)                                                              AS GrossBookings,
    MIN(f.DistanceKm)                                                     AS ShortestKm,
    MAX(f.DistanceKm)                                                     AS LongestKm,
    CAST(AVG(b.BookingValueAUD) AS decimal(18,2))                         AS AvgGrossBookingAUD
FROM rpt.fact_BookingEnriched AS b
JOIN rpt.dim_Flight  AS f ON f.FlightKey  = b.FlightKey
JOIN rpt.dim_Carrier AS c ON c.CarrierKey = f.CarrierKey
GROUP BY GROUPING SETS ((f.SectorType, c.CarrierModel), (c.CarrierModel))
ORDER BY GROUPING(f.SectorType), ShortestKm
;
GO

-- EQ-09. What does our network look like station by station, inbound against outbound?
--        Each flight is unpivoted into two rows, one per station role.
WITH FlightValue AS (
    SELECT
        f.FlightKey, f.OriginStationKey, f.DestinationStationKey,
        ISNULL(SUM(b.BookingValueAUD), 0)                                 AS GrossAUD,
        ISNULL(SUM(b.NetBookingValueAUD), 0)                              AS NetAUD
    FROM rpt.dim_Flight AS f
    LEFT JOIN rpt.fact_BookingEnriched AS b ON b.FlightKey = f.FlightKey  -- keep flights without bookings
    GROUP BY f.FlightKey, f.OriginStationKey, f.DestinationStationKey
)
SELECT
    s.IataCode,
    s.City,
    SUM(r.IsOutbound)                                                     AS Departures,
    SUM(1 - r.IsOutbound)                                                 AS Arrivals,
    SUM(CASE WHEN r.IsOutbound = 1 THEN v.GrossAUD ELSE 0 END)            AS OutboundGrossAUD,
    SUM(CASE WHEN r.IsOutbound = 0 THEN v.GrossAUD ELSE 0 END)            AS InboundGrossAUD,
    SUM(CASE WHEN r.IsOutbound = 1 THEN v.NetAUD ELSE 0 END)              AS OutboundNetAUD,
    SUM(CASE WHEN r.IsOutbound = 0 THEN v.NetAUD ELSE 0 END)              AS InboundNetAUD
FROM FlightValue AS v
CROSS APPLY (VALUES (v.OriginStationKey, 1), (v.DestinationStationKey, 0)) AS r(StationKey, IsOutbound)
JOIN rpt.dim_Station AS s ON s.StationKey = r.StationKey
GROUP BY s.IataCode, s.City
ORDER BY s.IataCode
;
GO
