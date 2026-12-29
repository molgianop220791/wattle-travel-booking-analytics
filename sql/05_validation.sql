/*==============================================================================
  05  Validation (dq)
  22 checks. Each compares an actual value with a known control value.
  Any FAIL blocks the release.
==============================================================================*/

CREATE OR ALTER VIEW dq.BuildValidation AS
WITH Fact AS (
    SELECT
        COUNT(*)                                                AS TotalRows,
        COUNT(DISTINCT TicketID)                                AS Tickets,
        SUM(IIF(PassengerKey IS NULL OR FlightKey IS NULL, 1, 0)) AS MissingKeys,
        SUM(BookingValueAUD)                                    AS GrossAUD,
        SUM(NetBookingValueAUD)                                 AS NetAUD,
        SUM(IsNetBooking)                                       AS NetRows,
        SUM(IsDuplicateBooking)                                 AS DuplicateRows,
        SUM(IIF(IsDuplicateBooking = 1, BookingValueAUD, 0))    AS DuplicateAUD,
        COUNT(DISTINCT FlightID)                                AS Flights,
        COUNT(DISTINCT PassengerID)                             AS Passengers,
        SUM(IIF(AgeAtDeparture BETWEEN 0 AND 120, 0, 1))        AS BadAges
    FROM rpt.fact_Booking
),
Flight AS (
    SELECT
        COUNT(*)                                                AS TotalRows,
        SUM(IIF(ExtractStatus <> 'Booked', 1, 0))               AS NoTickets,
        SUM(IsPlausibleSchedule)                                AS Plausible,
        SUM(IIF(ScheduleVerdict = 'IMPOSSIBLE', 1, 0))          AS Impossible,
        SUM(IIF(NaiveElapsedHours <> BlockHours, 1, 0))         AS NaiveWrong,
        SUM(IIF(DistanceKm IS NULL, 1, 0))                      AS NoDistance,
        SUM(IIF(d.DateKey IS NULL, 1, 0))                       AS NoDate
    FROM rpt.dim_Flight AS f
    LEFT JOIN rpt.dim_Date AS d ON d.DateKey = f.DepartureDateKey
),
Passenger AS (
    SELECT
        SUM(IIF(GivenName = '' OR FamilyName = '' OR FamilyName LIKE '% %', 1, 0)) AS BadNames,
        SUM(IIF(FrequentFlyerTier IS NULL, 1, 0))               AS NoTier,
        SUM(IIF(FrequentFlyerTier = 'None', 1, 0))              AS TextNone
    FROM rpt.dim_Passenger
),
Station AS (
    SELECT SUM(IIF(IataCode IS NULL, 1, 0)) AS Unmapped FROM rpt.dim_Station
)
SELECT
    c.CheckID,
    c.CheckName,
    c.ExpectedValue,
    c.ActualValue,
    IIF(c.ActualValue = c.ExpectedValue, 'PASS', 'FAIL')        AS Result      -- NULL counts as FAIL
FROM Fact AS b
CROSS JOIN Flight    AS f
CROSS JOIN Passenger AS p
CROSS JOIN Station   AS s
CROSS APPLY (VALUES
    ('V01', 'Booking rows',                                 CAST(54 AS decimal(18,2)), CAST(b.TotalRows AS decimal(18,2))),
    ('V02', 'Distinct tickets',                             54,     b.Tickets),
    ('V03', 'Bookings without a passenger or flight key',   0,      b.MissingKeys),
    ('V04', 'Gross booking value AUD',                      352600, b.GrossAUD),
    ('V05', 'Net booking value AUD',                        316000, b.NetAUD),
    ('V06', 'Net bookings',                                 49,     b.NetRows),
    ('V07', 'Duplicate bookings',                           5,      b.DuplicateRows),
    ('V08', 'Duplicate value AUD',                          36600,  b.DuplicateAUD),
    ('V09', 'Flights in the schedule',                      16,     f.TotalRows),
    ('V10', 'Flights outside the ticketing extract',        6,      f.NoTickets),
    ('V11', 'Flights with a plausible schedule',            4,      f.Plausible),
    ('V12', 'Flights with an impossible schedule',          3,      f.Impossible),
    ('V13', 'Flights where uncorrected duration is wrong',  13,     f.NaiveWrong),   -- fails if the feed is ever fixed, so the UTC logic gets reviewed
    ('V14', 'Names not split into two parts',               0,      p.BadNames),
    ('V15', 'Passengers with an unmapped tier',             0,      p.NoTier),
    ('V16', 'Passengers still showing the text None',       0,      p.TextNone),
    ('V17', 'Stations without a mapping',                   0,      s.Unmapped),
    ('V18', 'Flights without a route distance',             0,      f.NoDistance),
    ('V19', 'Flights outside the date table',               0,      f.NoDate),
    ('V20', 'Bookings with an invalid age',                 0,      b.BadAges),
    ('V21', 'Flights with bookings',                        10,     b.Flights),
    ('V22', 'Passengers with bookings',                     25,     b.Passengers)
) AS c(CheckID, CheckName, ExpectedValue, ActualValue);
GO

SELECT * FROM dq.BuildValidation ORDER BY Result, CheckID;

SELECT IIF(COUNT(*) = 22 AND SUM(IIF(Result = 'PASS', 0, 1)) = 0, 'READY', 'BLOCKED') AS ReleaseStatus
FROM dq.BuildValidation;
