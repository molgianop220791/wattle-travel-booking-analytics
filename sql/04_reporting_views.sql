/*==============================================================================
  04  Reporting layer (rpt)
  Star schema: one booking fact, five dimension views and a date table.
  dim_Station plays two roles, origin and destination.
  Rule numbers refer to docs/business-rules.md.
==============================================================================*/

CREATE OR ALTER VIEW rpt.dim_Station AS
SELECT
    ROW_NUMBER() OVER (ORDER BY SourceAirportID)                AS StationKey,
    SourceAirportID,
    IataCode, StationName, City,
    ISNULL(StateOrTerritory, 'N/A')                             AS StateOrTerritory,
    Country, NetworkRegion, TimeZoneName, UtcOffsetAug2025,
    Latitude, Longitude, IsAustralianStation
FROM stg.Station;
GO

CREATE OR ALTER VIEW rpt.dim_Carrier AS
SELECT
    ROW_NUMBER() OVER (ORDER BY SourceAirlineID)                AS CarrierKey,
    SourceAirlineID,
    CarrierCode, CarrierName, CarrierModel, Alliance, AocCountry, HubStation
FROM stg.Carrier;
GO

CREATE OR ALTER VIEW rpt.dim_FrequentFlyerTier AS
SELECT
    ROW_NUMBER() OVER (ORDER BY TierRank)                       AS TierKey,
    SourceStatus, TierName, TierRank, StatusCreditsRequired, LoungeAccess, PointsMultiplier
FROM ref.FrequentFlyerTier;
GO

CREATE OR ALTER VIEW rpt.dim_Passenger AS
SELECT
    ROW_NUMBER() OVER (ORDER BY p.PassengerID)                  AS PassengerKey,
    p.PassengerID,
    p.GivenName,
    p.FamilyName,
    CONCAT(p.GivenName, ' ', p.FamilyName)                      AS PassengerName,
    p.DateOfBirth,
    -- A status with no mapping stays NULL, so validation check V15 can catch it.
    CASE WHEN p.FrequentFlyerStatus IS NULL THEN 'No Status' ELSE t.TierName END AS FrequentFlyerTier,
    CASE WHEN p.FrequentFlyerStatus IS NULL THEN 0           ELSE t.TierRank END AS FrequentFlyerTierRank
FROM stg.Passenger AS p
LEFT JOIN rpt.dim_FrequentFlyerTier AS t ON t.SourceStatus = p.FrequentFlyerStatus;
GO

-- Flight is a dimension: the business event is a booking, not a departure.
-- Rule 2 sets the verdict. Rule 6 keeps flights that have no tickets.
CREATE OR ALTER VIEW rpt.dim_Flight AS
SELECT
    ROW_NUMBER() OVER (ORDER BY f.FlightID)                     AS FlightKey,
    f.FlightID,
    f.RouteCode,
    f.SectorType,
    f.DistanceKm,
    f.OriginIata,
    f.DestinationIata,
    org.StationKey                                              AS OriginStationKey,
    dst.StationKey                                              AS DestinationStationKey,
    c.CarrierKey,
    CONVERT(int, CONVERT(char(8), f.DepartureDateLocal, 112))   AS DepartureDateKey,
    f.DepartureDateLocal,
    f.DepartureLocal, f.ArrivalLocal,
    f.DepartureUtc,   f.ArrivalUtc,
    f.NaiveElapsedHours,
    f.BlockHours,
    f.ExpectedBlockHours,
    f.MinAcceptableBlockHours,
    f.MaxAcceptableBlockHours,
    v.ScheduleVerdict,
    IIF(v.ScheduleVerdict = 'PLAUSIBLE', 1, 0)                  AS IsPlausibleSchedule,
    IIF(EXISTS (SELECT 1 FROM stg.Ticket AS t WHERE t.FlightID = f.FlightID),
        'Booked', 'Not In Ticketing Extract')                   AS ExtractStatus
FROM stg.Flight AS f
LEFT JOIN rpt.dim_Station AS org ON org.SourceAirportID = f.SourceOriginID
LEFT JOIN rpt.dim_Station AS dst ON dst.SourceAirportID = f.SourceDestinationID
LEFT JOIN rpt.dim_Carrier AS c   ON c.SourceAirlineID   = f.SourceAirlineID
CROSS APPLY (SELECT CASE
    WHEN f.BlockHours IS NULL OR f.ExpectedBlockHours IS NULL THEN 'NOT CHECKED'
    WHEN f.BlockHours <= 0                                    THEN 'IMPOSSIBLE'
    WHEN f.BlockHours < f.MinAcceptableBlockHours             THEN 'TOO FAST'
    WHEN f.BlockHours > f.MaxAcceptableBlockHours             THEN 'TOO SLOW'
    ELSE 'PLAUSIBLE' END AS ScheduleVerdict) AS v;
GO

-- Date table for Australian financial year 2026 (1 July 2025 to 30 June 2026).
DROP TABLE IF EXISTS rpt.dim_Date;
CREATE TABLE rpt.dim_Date (
    DateKey               int          NOT NULL CONSTRAINT PK_dim_Date PRIMARY KEY,
    [Date]                date         NOT NULL CONSTRAINT UQ_dim_Date_Date UNIQUE,
    CalendarYear          int          NOT NULL,
    MonthNumber           int          NOT NULL,
    MonthName             varchar(20)  NOT NULL,
    DayName               varchar(20)  NOT NULL,
    IsWeekend             int          NOT NULL,
    FinancialYear         char(6)      NOT NULL,     -- labelled by the year it ends
    FinancialQuarter      int          NOT NULL,
    IsInScheduleWindow    int          NOT NULL,     -- schedule feed:   1 to 16 August 2025
    IsInTicketingExtract  int          NOT NULL      -- ticketing feed:  1 to 10 August 2025
);

WITH Numbers AS (
    SELECT TOP (DATEDIFF(day, '20250701', '20260701')) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
    FROM sys.all_columns
),
Calendar AS (
    SELECT DATEADD(day, n, CAST('20250701' AS date)) AS d FROM Numbers
)
INSERT INTO rpt.dim_Date
SELECT
    CONVERT(int, CONVERT(char(8), d, 112)),
    d,
    YEAR(d),
    MONTH(d),
    DATENAME(month, d),
    DATENAME(weekday, d),
    IIF(DATEDIFF(day, '19000101', d) % 7 >= 5, 1, 0),            -- 0 = Monday, does not depend on DATEFIRST
    CONCAT('FY', YEAR(DATEADD(month, 6, d))),
    DATEPART(quarter, DATEADD(month, 6, d)),
    IIF(d BETWEEN '20250801' AND '20250816', 1, 0),
    IIF(d BETWEEN '20250801' AND '20250810', 1, 0)
FROM Calendar;
GO

-- Grain: one row per ticket. Rules 4 and 5: duplicates are flagged, never deleted,
-- so gross and net values come from the same rows.
CREATE OR ALTER VIEW rpt.fact_Booking AS
SELECT
    t.TicketID,
    p.PassengerKey,
    f.FlightKey,
    f.DepartureDateKey,
    t.PassengerID,
    t.FlightID,
    t.BookingValueAUD,
    n.IsNetBooking,
    1 - n.IsNetBooking                                          AS IsDuplicateBooking,
    t.BookingValueAUD * n.IsNetBooking                          AS NetBookingValueAUD,
    -- Full years between birth and departure (rule 8)
    (CONVERT(int, CONVERT(char(8), f.DepartureDateLocal, 112))
     - CONVERT(int, CONVERT(char(8), p.DateOfBirth, 112))) / 10000 AS AgeAtDeparture
FROM stg.Ticket AS t
LEFT JOIN rpt.dim_Passenger AS p ON p.PassengerID = t.PassengerID
LEFT JOIN rpt.dim_Flight    AS f ON f.FlightID    = t.FlightID
CROSS APPLY (SELECT IIF(t.BookingSeqOnFlight = 1, 1, 0) AS IsNetBooking) AS n;
GO

CREATE OR ALTER VIEW rpt.fact_BookingEnriched AS
SELECT
    b.*,
    CASE WHEN b.AgeAtDeparture < 30 THEN 'Under 30'
         WHEN b.AgeAtDeparture < 40 THEN '30 to 39'
         WHEN b.AgeAtDeparture < 50 THEN '40 to 49'
         WHEN b.AgeAtDeparture >= 50 THEN '50 and over' END     AS AgeBand
FROM rpt.fact_Booking AS b;
GO
