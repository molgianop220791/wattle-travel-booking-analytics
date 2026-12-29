/*==============================================================================
  02  Source profiling
  Read-only checks on the five source tables, run before building any view.
  The structure is clean. The problems are in the meaning of the values.
==============================================================================*/

-- P1. Row count and key uniqueness per table
SELECT 'Airports' AS SourceTable, COUNT(*) AS TotalRows, COUNT(DISTINCT AirportID) AS DistinctKeys FROM dbo.Airports
UNION ALL SELECT 'Airlines',   COUNT(*), COUNT(DISTINCT AirlineID)   FROM dbo.Airlines
UNION ALL SELECT 'Flights',    COUNT(*), COUNT(DISTINCT FlightID)    FROM dbo.Flights
UNION ALL SELECT 'Passengers', COUNT(*), COUNT(DISTINCT PassengerID) FROM dbo.Passengers
UNION ALL SELECT 'Tickets',    COUNT(*), COUNT(DISTINCT TicketID)    FROM dbo.Tickets
;

-- P2. Rows whose foreign key has no parent (expected: 0 everywhere)
SELECT
    (SELECT COUNT(*) FROM dbo.Flights AS f WHERE NOT EXISTS (SELECT 1 FROM dbo.Airports   AS a WHERE a.AirportID   = f.Origin))      AS FlightsWithoutOrigin,
    (SELECT COUNT(*) FROM dbo.Flights AS f WHERE NOT EXISTS (SELECT 1 FROM dbo.Airports   AS a WHERE a.AirportID   = f.Destination)) AS FlightsWithoutDestination,
    (SELECT COUNT(*) FROM dbo.Flights AS f WHERE NOT EXISTS (SELECT 1 FROM dbo.Airlines   AS l WHERE l.AirlineID   = f.AirlineID))   AS FlightsWithoutAirline,
    (SELECT COUNT(*) FROM dbo.Tickets AS t WHERE NOT EXISTS (SELECT 1 FROM dbo.Flights    AS f WHERE f.FlightID    = t.FlightID))    AS TicketsWithoutFlight,
    (SELECT COUNT(*) FROM dbo.Tickets AS t WHERE NOT EXISTS (SELECT 1 FROM dbo.Passengers AS p WHERE p.PassengerID = t.PassengerID)) AS TicketsWithoutPassenger
;

-- P3. Same passenger, same flight, more than one ticket.
--     TicketID is unique, so a key check cannot find these.
SELECT PassengerID, FlightID, COUNT(*) AS Tickets, MIN(Price) AS LowestPrice, MAX(Price) AS HighestPrice
FROM dbo.Tickets
GROUP BY PassengerID, FlightID
HAVING COUNT(*) > 1
ORDER BY PassengerID, FlightID
;

-- P4. Frequent flyer status values. 'None' is a text value, so IS NULL finds nothing.
SELECT FrequentFlyerStatus, COUNT(*) AS Passengers
FROM dbo.Passengers
GROUP BY FrequentFlyerStatus
ORDER BY Passengers DESC
;

-- P5. Elapsed hours without timezone correction. A row at or below zero is impossible,
--     but a positive number can be wrong too: departure and arrival are local times
--     at two different stations.
SELECT
    FlightID, Origin, Destination, DepartureTime, ArrivalTime,
    CAST(DATEDIFF(minute, DepartureTime, ArrivalTime) / 60.0 AS decimal(8,2)) AS UncorrectedHours
FROM dbo.Flights
ORDER BY FlightID
;

-- P6. First and last departure, with and without tickets.
--     The two date ranges do not overlap: tickets stop before the schedule does.
SELECT
    x.TicketStatus,
    COUNT(*)                               AS Flights,
    MIN(CAST(f.DepartureTime AS date))     AS FirstDeparture,
    MAX(CAST(f.DepartureTime AS date))     AS LastDeparture
FROM dbo.Flights AS f
CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.Tickets AS t WHERE t.FlightID = f.FlightID)
                         THEN 'Has tickets' ELSE 'No tickets' END AS TicketStatus) AS x
GROUP BY x.TicketStatus
;
