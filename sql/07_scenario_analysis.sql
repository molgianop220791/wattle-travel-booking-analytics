/*==============================================================================
  07  Scenario analysis
  Six exploratory questions: schedule, ticket activity, name quality,
  cross-carrier travel, route concentration (Pareto) and outliers (IQR).
==============================================================================*/

-- 1. List all flights departing in August 2025, including the flight ID, route code, origin and destination station names, carrier name, departure and arrival times, schedule verdict, and extract status. Order the results by departure time in ascending order.
select
	f.FlightID,
	f.RouteCode,
	so.StationName as OriginStation,
	sd.StationName as DestinationStation,
	c.CarrierName,
	f.DepartureLocal,
	f.ArrivalLocal,
	f.ScheduleVerdict,
	f.ExtractStatus
from rpt.dim_Flight as f
left join rpt.dim_Carrier as c on f.CarrierKey = c.CarrierKey
left join rpt.dim_Station as so on f.OriginStationKey = so.StationKey
left join rpt.dim_Station as sd on f.DestinationStationKey = sd.StationKey
where f.DepartureLocal >= '2025-08-01' and f.DepartureLocal < '2025-09-01'
order by f.DepartureLocal asc
;

-- 1a. List all flights operated by "Southern Cross Airways", including the flight ID, route code, origin and destination station names, carrier name, departure and arrival times, schedule verdict, and extract status. 
select
	f.FlightID,
	f.RouteCode,
	so.StationName as OriginStation,
	sd.StationName as DestinationStation,
	c.CarrierName,
	f.DepartureLocal,
	f.ArrivalLocal,
	f.ScheduleVerdict,
	f.ExtractStatus
from rpt.dim_Flight as f
left join rpt.dim_Carrier as c on f.CarrierKey = c.CarrierKey
left join rpt.dim_Station as so on f.OriginStationKey = so.StationKey
left join rpt.dim_Station as sd on f.DestinationStationKey = sd.StationKey
where c.CarrierName = 'Southern Cross Airways'
;


-- 2. For each flight, list the flight ID, route code, departure date, departure day name, total number of tickets booked, total number of distinct passengers booked, total booking value in AUD, and average booking value in AUD. Order the results by flight ID in ascending order.
select
	b.FlightID,
	f.RouteCode as Route,
	d.Date as DepartureDate,
	d.DayName as DepartureDay,
	COUNT (b.TicketID) as TicketCount,
	COUNT(distinct b.PassengerID) as PassengerCount,
	CAST(SUM (b.BookingValueAUD) as decimal(18,2)) as TotalBookingValueAUD,
	CAST(AVG(b.BookingValueAUD) as decimal(18,2)) as AverageBookingValueAUD
	from rpt.fact_BookingEnriched as b
left join rpt.dim_Flight as f on b.FlightKey = f.FlightKey
left join rpt.dim_Date as d on b.DepartureDateKey = d.DateKey
group by b.FlightID, f.RouteCode, d.Date, d.DayName
order by FlightID
;

-- 3. List all passengers with their given name and family name, along with the length of each name.

SELECT
    PassengerID,
	FullNameSource,
	GivenName,
	FamilyName,
    CASE WHEN FullNameSource IS NULL OR FullNameSource = '' THEN 1 ELSE 0 END AS IsBlankFullName,
    CASE WHEN FullNameSource LIKE ' %' THEN 1 ELSE 0 END AS HasLeadingSpace,
    CASE WHEN LEN(FullNameSource) <> DATALENGTH(FullNameSource) THEN 1 ELSE 0 END AS HasTrailingSpace,
	CASE WHEN CHARINDEX('  ',FullNameSource) > 0 THEN 1 ELSE 0 END AS HasDoubleSpace,
	CASE WHEN LEN(GivenName) < 3 THEN 1 ELSE 0 END AS IsShortGivenName,
	CASE WHEN GivenName IS NULL OR GivenName = '' THEN 1 ELSE 0 END AS IsBlankGivenName,
	CASE WHEN LEN(FamilyName) < 3 THEN 1 ELSE 0 END AS IsShortFamilyName,
	CASE WHEN FamilyName IS NULL OR FamilyName = '' THEN 1 ELSE 0 END AS IsBlankFamilyName,
	CASE WHEN FamilyName LIKE '% %' THEN 1 ELSE 0 END AS IsMultiWordFamilyName
FROM stg.Passenger
;

WITH PassengerNameFlags AS (
	SELECT
		PassengerID,
		FullNameSource,
		GivenName,
		FamilyName,
    CASE WHEN FullNameSource IS NULL OR FullNameSource = '' THEN 1 ELSE 0 END AS IsBlankFullName,
    CASE WHEN FullNameSource LIKE ' %' THEN 1 ELSE 0 END AS HasLeadingSpace,
    CASE WHEN LEN(FullNameSource) <> DATALENGTH(FullNameSource) THEN 1 ELSE 0 END AS HasTrailingSpace,
	CASE WHEN CHARINDEX('  ',FullNameSource) > 0 THEN 1 ELSE 0 END AS HasDoubleSpace,
	CASE WHEN LEN(GivenName) < 3 THEN 1 ELSE 0 END AS IsShortGivenName,
	CASE WHEN GivenName IS NULL OR GivenName = '' THEN 1 ELSE 0 END AS IsBlankGivenName,
	CASE WHEN LEN(FamilyName) < 3 THEN 1 ELSE 0 END AS IsShortFamilyName,
	CASE WHEN FamilyName IS NULL OR FamilyName = '' THEN 1 ELSE 0 END AS IsBlankFamilyName,
	CASE WHEN FamilyName LIKE '% %' THEN 1 ELSE 0 END AS IsMultiWordFamilyName
	FROM stg.Passenger
	)
Select 
	COUNT(*) AS PassengersChecked,
	SUM(IsBlankFullName) AS TotalBlankFullName,
	SUM(HasLeadingSpace) AS TotalLeadingSpace,
	SUM(HasTrailingSpace) AS TotalTrailingSpace,
	SUM(HasDoubleSpace) AS TotalDoubleSpace,
	SUM(IsShortGivenName) AS TotalShortGivenName,
	SUM(IsBlankGivenName) AS TotalBlankGivenName,
	SUM(IsShortFamilyName) AS TotalShortFamilyName,
	SUM(IsBlankFamilyName) AS TotalBlankFamilyName,
	SUM(IsMultiWordFamilyName) AS TotalMultiWordFamilyName
From PassengerNameFlags
;

-- 3. Test case for passenger name flags
WITH TestNames AS (
    SELECT * FROM (VALUES
        (1, 'Maria Lopez',       'Maria', 'Lopez'),      -- clean
        (2, ' Maria Lopez',      'Maria', 'Lopez'),      -- leading space
        (3, 'Maria Lopez ',      'Maria', 'Lopez'),      -- trailing space
        (4, 'Maria  Lopez',      'Maria', 'Lopez'),      -- double space
        (5, '',                 '',      ''),          -- blank
        (6, 'Al Wu',            'Al',    'Wu'),        -- short names
        (7, 'Jan Van Der Berg', 'Jan',   'Van Der Berg') -- multi-word family name
    ) AS t(PassengerID, FullNameSource, GivenName, FamilyName)
)
SELECT PassengerID,
	FullNameSource,
	GivenName,
	FamilyName,
    CASE WHEN FullNameSource IS NULL OR FullNameSource = '' THEN 1 ELSE 0 END AS IsBlankFullName,
    CASE WHEN FullNameSource LIKE ' %' THEN 1 ELSE 0 END AS HasLeadingSpace,
    CASE WHEN LEN(FullNameSource) <> DATALENGTH(FullNameSource) THEN 1 ELSE 0 END AS HasTrailingSpace,
	CASE WHEN CHARINDEX('  ',FullNameSource) > 0 THEN 1 ELSE 0 END AS HasDoubleSpace,
	CASE WHEN LEN(GivenName) < 3 THEN 1 ELSE 0 END AS IsShortGivenName,
	CASE WHEN GivenName IS NULL OR GivenName = '' THEN 1 ELSE 0 END AS IsBlankGivenName,
	CASE WHEN LEN(FamilyName) < 3 THEN 1 ELSE 0 END AS IsShortFamilyName,
	CASE WHEN FamilyName IS NULL OR FamilyName = '' THEN 1 ELSE 0 END AS IsBlankFamilyName,
	CASE WHEN FamilyName LIKE '% %' THEN 1 ELSE 0 END AS IsMultiWordFamilyName
FROM TestNames
;


-- 4. Passengers who booked on more than one carrier
WITH PassengerCarrier AS (
    -- Step 1: attach the carrier to every ticket row
    SELECT
        b.PassengerID,
        b.FlightID,
        c.CarrierCode,
        b.BookingValueAUD,
        b.NetBookingValueAUD,
        b.IsNetBooking
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight  AS f ON f.FlightKey  = b.FlightKey
    JOIN rpt.dim_Carrier AS c ON c.CarrierKey = f.CarrierKey
),
PassengerSummary AS (
    -- Step 2: one row per passenger, keep only those on 2+ carriers
    SELECT
        PassengerID,
        COUNT(DISTINCT CarrierCode) AS DistinctCarriers,
        COUNT(DISTINCT FlightID)    AS DistinctFlights,
        COUNT(*)                    AS GrossBookings,
        SUM(IsNetBooking)           AS NetBookings,
        SUM(BookingValueAUD)        AS GrossBookingValueAUD,
        SUM(NetBookingValueAUD)     AS NetBookingValueAUD
    FROM PassengerCarrier
    GROUP BY PassengerID
    HAVING COUNT(DISTINCT CarrierCode) >= 2
),
CarrierList AS (
    -- Step 3: list the carriers per passenger.
    -- STRING_AGG has no DISTINCT option in SQL Server, so de-duplicate first.
    SELECT
        PassengerID,
        STRING_AGG(CarrierCode, ', ') WITHIN GROUP (ORDER BY CarrierCode) AS CarriersUsed
    FROM (SELECT DISTINCT PassengerID, CarrierCode FROM PassengerCarrier) AS pc
    GROUP BY PassengerID
)
-- Step 4: add names, ranks and a simple value segment (extension challenge)
SELECT
    ps.PassengerID,
    p.PassengerName,
    p.FrequentFlyerTier,
    cl.CarriersUsed,
    ps.DistinctCarriers,
    ps.DistinctFlights,
    ps.GrossBookings,
    ps.NetBookings,
    ps.GrossBookingValueAUD,
    ps.NetBookingValueAUD,
    RANK() OVER (ORDER BY ps.NetBookingValueAUD   DESC) AS NetValueRank,
    RANK() OVER (ORDER BY ps.GrossBookingValueAUD DESC) AS GrossValueRank,
    CASE WHEN ps.NetBookingValueAUD >= AVG(ps.NetBookingValueAUD) OVER ()
         THEN 'High-value multi-carrier'
         ELSE 'Occasional multi-carrier' END AS ValueSegment
FROM PassengerSummary AS ps
JOIN CarrierList       AS cl ON cl.PassengerID = ps.PassengerID
JOIN rpt.dim_Passenger AS p  ON p.PassengerID  = ps.PassengerID
ORDER BY NetValueRank, ps.PassengerID
;


/* 5. Route concentration of NET booking value (Pareto)
   Net basis = duplicate-adjusted. Booking value is NOT fare, yield or revenue per km. */

WITH RouteNet AS (
    -- Step 1: one row per route, net values only
    SELECT
        f.RouteCode,
        f.SectorType,
        SUM(b.IsNetBooking)       AS NetBookings,
        SUM(b.NetBookingValueAUD) AS NetBookingValueAUD
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
    GROUP BY f.RouteCode, f.SectorType
),
Ranked AS (
    -- Step 2: rank, share and running total using window functions
    SELECT
        RouteCode,
        SectorType,
        NetBookings,
        NetBookingValueAUD,
        RANK() OVER (ORDER BY NetBookingValueAUD DESC) AS RouteRank,
        SUM(NetBookingValueAUD) OVER ()                AS TotalNetAUD,
        SUM(NetBookingValueAUD) OVER (ORDER BY NetBookingValueAUD DESC, RouteCode
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeNetAUD
    FROM RouteNet
)
-- Step 3: percentages and the Pareto group
SELECT
    RouteRank,
    RouteCode,
    SectorType,
    NetBookings,
    NetBookingValueAUD,
    CAST(100.0 * NetBookingValueAUD / TotalNetAUD AS decimal(6,2)) AS PctOfTotalNet,
    CumulativeNetAUD,
    CAST(100.0 * CumulativeNetAUD   / TotalNetAUD AS decimal(6,2)) AS CumulativePctOfNet,
    -- a route belongs to the "top 80%" group if the total BEFORE it was still under 80%
    CASE WHEN 100.0 * (CumulativeNetAUD - NetBookingValueAUD) / TotalNetAUD < 80
         THEN 'Top 80% group' ELSE 'Tail' END AS ParetoGroup
FROM Ranked
ORDER BY RouteRank
;

-- 5a. concentration WITHIN each sector type
WITH RouteNet AS (
    SELECT f.RouteCode, f.SectorType, SUM(b.NetBookingValueAUD) AS NetBookingValueAUD
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
    GROUP BY f.RouteCode, f.SectorType
)
SELECT
    SectorType,
    RouteCode,
    NetBookingValueAUD,
    COUNT(*) OVER (PARTITION BY SectorType)                                  AS RoutesInSector,
    CAST(100.0 * NetBookingValueAUD
         / SUM(NetBookingValueAUD) OVER (PARTITION BY SectorType) AS decimal(6,2)) AS PctOfSectorNet,
    CAST(100.0 * SUM(NetBookingValueAUD) OVER (PARTITION BY SectorType)
         / SUM(NetBookingValueAUD) OVER ()                       AS decimal(6,2)) AS SectorPctOfTotalNet
FROM RouteNet
ORDER BY SectorType, NetBookingValueAUD DESC
;


-- 6.  Flag unusual booking values within each route using the IQR method.
   --Set @NetOnly = 1 for duplicate-adjusted (net) bookings, 0 for all gross ticket rows.
   -- An outlier is a review candidate, not proof of fraud or pricing error.

DECLARE @NetOnly bit = 1;

WITH Bookings AS (
    -- Step 1: one row per ticket, with its route; basis controlled by @NetOnly
    SELECT
        b.TicketID,
        b.PassengerID,
        f.RouteCode,
        f.SectorType,
        b.BookingValueAUD,
        b.IsDuplicateBooking
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
    WHERE @NetOnly = 0 OR b.IsNetBooking = 1
),
Quartiles AS (
    -- Step 2: route-level quartiles. In SQL Server PERCENTILE_CONT is a window function.
    SELECT
        *,
        COUNT(*) OVER (PARTITION BY RouteCode) AS RouteBookings,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY BookingValueAUD)
            OVER (PARTITION BY RouteCode) AS Q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY BookingValueAUD)
            OVER (PARTITION BY RouteCode) AS Q3
    FROM Bookings
),
Fences AS (
    -- Step 3: IQR and the statistical fences
    SELECT
        *,
        Q3 - Q1                   AS IQR,
        Q3 + 1.5 * (Q3 - Q1)      AS UpperFence,
        Q1 - 1.5 * (Q3 - Q1)      AS LowerFence
    FROM Quartiles
)
-- Step 4a: row-level flags (the review list)
SELECT
    RouteCode,
    SectorType,
    TicketID,
    PassengerID,
    BookingValueAUD,
    RouteBookings,
    CAST(Q1 AS decimal(18,2))         AS Q1,
    CAST(Q3 AS decimal(18,2))         AS Q3,
    CAST(IQR AS decimal(18,2))        AS IQR,
    CAST(UpperFence AS decimal(18,2)) AS UpperFence,
    CASE WHEN BookingValueAUD > UpperFence THEN 'Above upper fence'
         WHEN BookingValueAUD < LowerFence THEN 'Below lower fence'
         ELSE 'Within range' END     AS ValueFlag,
    CASE WHEN IQR = 0 THEN 'IQR is zero, fence unreliable' ELSE '' END AS FenceWarning
FROM Fences
WHERE BookingValueAUD > UpperFence          -- remove this line to see every row
ORDER BY RouteCode, BookingValueAUD DESC
;

GO

-- 6. Summary by route
DECLARE @NetOnly bit = 1;

WITH Bookings AS (
    -- Step 1: one row per ticket, with its route; basis controlled by @NetOnly
    SELECT
        b.TicketID,
        b.PassengerID,
        f.RouteCode,
        f.SectorType,
        b.BookingValueAUD,
        b.IsDuplicateBooking
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
    WHERE @NetOnly = 0 OR b.IsNetBooking = 1
),
Quartiles AS (
    -- Step 2: route-level quartiles. In SQL Server PERCENTILE_CONT is a window function.
    SELECT
        *,
        COUNT(*) OVER (PARTITION BY RouteCode) AS RouteBookings,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY BookingValueAUD)
            OVER (PARTITION BY RouteCode) AS Q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY BookingValueAUD)
            OVER (PARTITION BY RouteCode) AS Q3
    FROM Bookings
),
Fences AS (
    -- Step 3: IQR and the statistical fences
    SELECT
        *,
        Q3 - Q1                   AS IQR,
        Q3 + 1.5 * (Q3 - Q1)      AS UpperFence,
        Q1 - 1.5 * (Q3 - Q1)      AS LowerFence
    FROM Quartiles
)
-- Step 4b: summary by route
SELECT
    RouteCode,
    MAX(RouteBookings)                                            AS RouteBookings,
    SUM(CASE WHEN BookingValueAUD > UpperFence THEN 1 ELSE 0 END) AS AboveUpperFence,
    CAST(MAX(UpperFence) AS decimal(18,2))                        AS UpperFence,
    MAX(CASE WHEN BookingValueAUD > UpperFence THEN BookingValueAUD END) AS HighestFlaggedValueAUD
FROM Fences
GROUP BY RouteCode
ORDER BY AboveUpperFence DESC, RouteCode
;


/*==============================================================================
  Extensions to the six scenarios above
==============================================================================*/
GO

-- A1. (Scenario 1, extension) Compare one carrier's schedule with the full network
DECLARE @CarrierName varchar(100) = 'Southern Cross Airways';

SELECT
    v.Scope,
    COUNT(*)                                                              AS Flights,
    COUNT(DISTINCT f.RouteCode)                                           AS Routes,
    MIN(f.DepartureLocal)                                                 AS FirstDeparture,
    MAX(f.DepartureLocal)                                                 AS LastDeparture,
    SUM(f.IsPlausibleSchedule)                                            AS PlausibleFlights,
    SUM(CASE WHEN f.ExtractStatus = 'Booked' THEN 1 ELSE 0 END)           AS FlightsInTicketingExtract
FROM rpt.dim_Flight AS f
JOIN rpt.dim_Carrier AS c ON c.CarrierKey = f.CarrierKey
CROSS APPLY (VALUES ('Full network'),
                    (CASE WHEN c.CarrierName = @CarrierName THEN c.CarrierName END)) AS v(Scope)
WHERE v.Scope IS NOT NULL
GROUP BY v.Scope
ORDER BY Flights DESC
;
GO

-- A2. (Scenario 2) Ticket activity by departure weekday
--     Ten departure days only, so some weekdays have two flights and others one.
SELECT
    d.DayName                                                             AS DepartureDay,
    COUNT(DISTINCT b.FlightID)                                            AS Flights,
    COUNT(b.TicketID)                                                     AS GrossBookings,
    SUM(b.IsNetBooking)                                                   AS NetBookings,
    COUNT(DISTINCT b.PassengerID)                                         AS DistinctPassengers,
    SUM(b.BookingValueAUD)                                                AS GrossBookingValueAUD,
    SUM(b.NetBookingValueAUD)                                             AS NetBookingValueAUD,
    CAST(AVG(b.BookingValueAUD) AS decimal(18,2))                         AS AvgGrossBookingAUD
FROM rpt.fact_BookingEnriched AS b
JOIN rpt.dim_Date AS d ON d.DateKey = b.DepartureDateKey
GROUP BY d.DayName, DATEDIFF(day, '19000101', d.[Date]) % 7               -- 0 = Monday
ORDER BY DATEDIFF(day, '19000101', d.[Date]) % 7
;
GO

-- A3. (Scenario 3) Name quality exception list, one row per passenger and issue
--     Priority 1 = fix, 2 = clean up, 3 = human review (may be a valid name).
--     Zero rows is a valid answer: it means no name broke a rule.
SELECT
    i.Priority,
    i.IssueCategory,
    p.PassengerID,
    p.FullNameSource,
    p.GivenName,
    p.FamilyName
FROM stg.Passenger AS p
CROSS APPLY (VALUES
    (1, 'Missing given or family name',
        CASE WHEN ISNULL(p.GivenName, '') = '' OR ISNULL(p.FamilyName, '') = '' THEN 1 ELSE 0 END),
    (2, 'Leading, trailing or double space',
        CASE WHEN p.FullNameSource LIKE ' %' OR p.FullNameSource LIKE '% ' OR p.FullNameSource LIKE '%  %' THEN 1 ELSE 0 END),
    (3, 'Short name, human review',
        CASE WHEN LEN(p.GivenName) BETWEEN 1 AND 2 OR LEN(p.FamilyName) BETWEEN 1 AND 2 THEN 1 ELSE 0 END),
    (3, 'Multi-word family name, human review',
        CASE WHEN p.FamilyName LIKE '% %' THEN 1 ELSE 0 END)
) AS i(Priority, IssueCategory, IsIssue)
WHERE i.IsIssue = 1
ORDER BY i.Priority, i.IssueCategory, p.PassengerID
;
GO

-- A4. (Scenario 6, extension) Outlier count per route: gross against net bookings
WITH Basis AS (
    SELECT v.Basis, f.RouteCode, b.BookingValueAUD
    FROM rpt.fact_BookingEnriched AS b
    JOIN rpt.dim_Flight AS f ON f.FlightKey = b.FlightKey
    CROSS APPLY (VALUES ('Gross'), (CASE WHEN b.IsNetBooking = 1 THEN 'Net' END)) AS v(Basis)
    WHERE v.Basis IS NOT NULL
),
Quartiles AS (
    SELECT *,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY BookingValueAUD) OVER (PARTITION BY Basis, RouteCode) AS Q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY BookingValueAUD) OVER (PARTITION BY Basis, RouteCode) AS Q3
    FROM Basis
)
SELECT
    RouteCode,
    SUM(CASE WHEN Basis = 'Gross' THEN 1 ELSE 0 END)                      AS GrossBookings,
    SUM(CASE WHEN Basis = 'Gross' AND BookingValueAUD > Q3 + 1.5 * (Q3 - Q1) THEN 1 ELSE 0 END) AS GrossAboveFence,
    SUM(CASE WHEN Basis = 'Net' THEN 1 ELSE 0 END)                        AS NetBookings,
    SUM(CASE WHEN Basis = 'Net' AND BookingValueAUD > Q3 + 1.5 * (Q3 - Q1) THEN 1 ELSE 0 END)   AS NetAboveFence
FROM Quartiles
GROUP BY RouteCode
ORDER BY RouteCode
;
GO
