/*==============================================================================
  03  Staging views (stg)
  One view per source table. Adds mappings, UTC times and duplicate sequence.
  No row is removed here. Rule numbers refer to docs/business-rules.md.
==============================================================================*/

CREATE OR ALTER VIEW stg.Station AS
SELECT
    a.AirportID  AS SourceAirportID,
    a.Location   AS SourceLocation,
    m.IataCode, m.StationName, m.City, m.StateOrTerritory, m.Country,
    m.NetworkRegion, m.TimeZoneName, m.UtcOffsetAug2025,
    m.Latitude, m.Longitude, m.IsAustralianStation
FROM dbo.Airports AS a
LEFT JOIN ref.StationMapping AS m ON m.SourceAirportID = a.AirportID;   -- LEFT keeps unmapped rows visible
GO

CREATE OR ALTER VIEW stg.Carrier AS
SELECT
    l.AirlineID  AS SourceAirlineID,
    l.Name       AS SourceAirlineName,
    m.CarrierCode, m.CarrierName, m.AocCountry, m.CarrierModel, m.Alliance, m.HubStation
FROM dbo.Airlines AS l
LEFT JOIN ref.CarrierMapping AS m ON m.SourceAirlineID = l.AirlineID;
GO

-- Rule 1: source times are local, so both ends move to UTC before subtracting.
-- Rule 3: a flight belongs to its local departure date.
CREATE OR ALTER VIEW stg.Flight AS
SELECT
    f.FlightID,
    f.Origin                                                    AS SourceOriginID,
    f.Destination                                               AS SourceDestinationID,
    f.AirlineID                                                 AS SourceAirlineID,
    org.IataCode                                                AS OriginIata,
    dst.IataCode                                                AS DestinationIata,
    r.RouteCode,
    r.SectorType,
    r.DistanceKm,
    r.ExpectedBlockHours,
    r.MinAcceptableBlockHours,
    r.MaxAcceptableBlockHours,
    f.DepartureTime                                             AS DepartureLocal,
    f.ArrivalTime                                               AS ArrivalLocal,
    utc.DepartureUtc,
    utc.ArrivalUtc,
    CAST(f.DepartureTime AS date)                               AS DepartureDateLocal,
    CAST(DATEDIFF(minute, f.DepartureTime,  f.ArrivalTime)  / 60.0 AS decimal(8,2)) AS NaiveElapsedHours,  -- kept as evidence only
    CAST(DATEDIFF(minute, utc.DepartureUtc, utc.ArrivalUtc) / 60.0 AS decimal(8,2)) AS BlockHours
FROM dbo.Flights AS f
LEFT JOIN ref.StationMapping AS org ON org.SourceAirportID = f.Origin
LEFT JOIN ref.StationMapping AS dst ON dst.SourceAirportID = f.Destination
LEFT JOIN ref.RouteDistance  AS r   ON r.OriginIata = org.IataCode AND r.DestinationIata = dst.IataCode
CROSS APPLY (SELECT
    DATEADD(minute, CAST(-60 * org.UtcOffsetAug2025 AS int), f.DepartureTime) AS DepartureUtc,
    DATEADD(minute, CAST(-60 * dst.UtcOffsetAug2025 AS int), f.ArrivalTime)   AS ArrivalUtc
) AS utc;
GO

-- Rule 7: the text 'None' becomes NULL. Names split on the first space.
CREATE OR ALTER VIEW stg.Passenger AS
SELECT
    p.PassengerID,
    p.Name                                                      AS FullNameSource,
    TRIM(LEFT(p.Name, s.FirstSpace - 1))                        AS GivenName,
    TRIM(SUBSTRING(p.Name, s.FirstSpace, LEN(p.Name)))          AS FamilyName,
    p.DOB                                                       AS DateOfBirth,
    NULLIF(p.FrequentFlyerStatus, 'None')                       AS FrequentFlyerStatus
FROM dbo.Passengers AS p
CROSS APPLY (SELECT CHARINDEX(' ', p.Name + ' ') AS FirstSpace) AS s;
GO

-- Rule 4: a duplicate shares PassengerID and FlightID. Sequence 1 is the booking to keep.
CREATE OR ALTER VIEW stg.Ticket AS
SELECT
    TicketID,
    PassengerID,
    FlightID,
    Price                                                       AS BookingValueAUD,
    ROW_NUMBER() OVER (PARTITION BY PassengerID, FlightID ORDER BY TicketID) AS BookingSeqOnFlight,
    COUNT(*)     OVER (PARTITION BY PassengerID, FlightID)                   AS BookingsOnFlight
FROM dbo.Tickets;
GO
