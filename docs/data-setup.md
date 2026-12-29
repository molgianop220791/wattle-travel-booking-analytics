# Data setup

The data is synthetic and included in the scripts. This page describes its structure.

## 1. Source tables

`sql/00_source_data.sql` creates and loads these five tables in the `dbo` schema. Run it once, in an empty database.

| Table | Rows | Columns |
|---|---|---|
| `Airports` | 5 | `AirportID` int, `Name` varchar(100), `Location` varchar(100), `Country` varchar(50) |
| `Airlines` | 5 | `AirlineID` int, `Name` varchar(100), `Country` varchar(50) |
| `Flights` | 16 | `FlightID` int, `Origin` int, `Destination` int, `DepartureTime` datetime, `ArrivalTime` datetime, `AirlineID` int |
| `Passengers` | 25 | `PassengerID` int, `Name` varchar(100), `DOB` date, `FrequentFlyerStatus` varchar(50) |
| `Tickets` | 54 | `TicketID` int, `PassengerID` int, `FlightID` int, `Price` decimal(10,2) |

The first column of each table is its key. `DepartureTime` is local time at the origin, and `ArrivalTime` is local time at the destination.

## 2. Reference tables

`sql/01_schemas_and_reference_tables.sql` creates and loads these tables.

| Table | One row per |
|---|---|
| `ref.StationMapping` | source airport, with its UTC offset |
| `ref.CarrierMapping` | source airline |
| `ref.RouteDistance` | origin and destination pair, with distance and accepted block hours |
| `ref.FrequentFlyerTier` | frequent flyer status, including `None` |

## 3. Build and check

Run scripts `02` to `05` in order. The last result of `05_validation.sql` must be `READY`. If it is `BLOCKED`, look at the rows marked `FAIL` above it.
