/*==============================================================================
  01  Schemas and reference tables
  Run after 00_source_data.sql.
  Rerunning is safe: a table that already has rows is left unchanged.
==============================================================================*/

IF SCHEMA_ID('ref') IS NULL EXEC ('CREATE SCHEMA ref');   -- governed mappings
IF SCHEMA_ID('stg') IS NULL EXEC ('CREATE SCHEMA stg');   -- one view per source table
IF SCHEMA_ID('rpt') IS NULL EXEC ('CREATE SCHEMA rpt');   -- star schema for reporting
IF SCHEMA_ID('dq')  IS NULL EXEC ('CREATE SCHEMA dq');    -- validation only
GO

IF OBJECT_ID('ref.StationMapping') IS NULL
CREATE TABLE ref.StationMapping (
    SourceAirportID      int           NOT NULL CONSTRAINT PK_StationMapping PRIMARY KEY,
    SourceAirportName    varchar(100)  NOT NULL,
    SourceLocation       varchar(100)  NOT NULL,
    SourceCountry        varchar(50)   NOT NULL,
    IataCode             char(3)       NOT NULL CONSTRAINT UQ_StationMapping_Iata UNIQUE,
    StationName          varchar(100)  NOT NULL,
    City                 varchar(60)   NOT NULL,
    StateOrTerritory     varchar(10)   NULL,
    Country              varchar(60)   NOT NULL,
    NetworkRegion        varchar(40)   NOT NULL,
    TimeZoneName         varchar(60)   NOT NULL,
    UtcOffsetAug2025     decimal(4,1)  NOT NULL,          -- valid for August 2025 only, no daylight saving change
    Latitude             decimal(9,4)  NOT NULL,
    Longitude            decimal(9,4)  NOT NULL,
    IsAustralianStation  char(1)       NOT NULL
);

IF OBJECT_ID('ref.CarrierMapping') IS NULL
CREATE TABLE ref.CarrierMapping (
    SourceAirlineID      int           NOT NULL CONSTRAINT PK_CarrierMapping PRIMARY KEY,
    SourceAirlineName    varchar(100)  NOT NULL,
    SourceCountry        varchar(50)   NOT NULL,
    CarrierCode          char(2)       NOT NULL CONSTRAINT UQ_CarrierMapping_Code UNIQUE,
    CarrierName          varchar(100)  NOT NULL,
    AocCountry           varchar(60)   NOT NULL,
    CarrierModel         varchar(20)   NOT NULL,
    Alliance             varchar(40)   NOT NULL,
    HubStation           char(3)       NOT NULL
);

IF OBJECT_ID('ref.RouteDistance') IS NULL
CREATE TABLE ref.RouteDistance (
    RouteCode                varchar(7)    NOT NULL CONSTRAINT PK_RouteDistance PRIMARY KEY,
    OriginIata               char(3)       NOT NULL,
    DestinationIata          char(3)       NOT NULL,
    SectorType               varchar(20)   NOT NULL,
    DistanceKm               decimal(9,1)  NOT NULL,
    ExpectedBlockHours       decimal(6,2)  NOT NULL,
    MinAcceptableBlockHours  decimal(6,2)  NOT NULL,
    MaxAcceptableBlockHours  decimal(6,2)  NOT NULL
);

IF OBJECT_ID('ref.FrequentFlyerTier') IS NULL
CREATE TABLE ref.FrequentFlyerTier (
    SourceStatus           varchar(50)   NOT NULL CONSTRAINT PK_FrequentFlyerTier PRIMARY KEY,
    TierName               varchar(30)   NOT NULL,
    TierRank               int           NOT NULL,
    StatusCreditsRequired  int           NOT NULL,
    LoungeAccess           char(1)       NOT NULL,
    PointsMultiplier       decimal(4,2)  NOT NULL,
    Notes                  varchar(200)  NULL
);
GO

IF NOT EXISTS (SELECT 1 FROM ref.StationMapping)
INSERT INTO ref.StationMapping
    (SourceAirportID, SourceAirportName, SourceLocation, SourceCountry, IataCode, StationName, City, StateOrTerritory, Country, NetworkRegion, TimeZoneName, UtcOffsetAug2025, Latitude, Longitude, IsAustralianStation)
VALUES
    (1, 'Indira Gandhi International Airport', 'Delhi', 'India', 'SYD', 'Sydney Kingsford Smith Airport', 'Sydney', 'NSW', 'Australia', 'Domestic', 'Australia/Sydney', 10.0, -33.9399, 151.1753, 'Y'),
    (2, 'Chhatrapati Shivaji Maharaj International Airport', 'Mumbai', 'India', 'MEL', 'Melbourne Tullamarine Airport', 'Melbourne', 'VIC', 'Australia', 'Domestic', 'Australia/Melbourne', 10.0, -37.6690, 144.8410, 'Y'),
    (3, 'Heathrow Airport', 'London', 'UK', 'SIN', 'Singapore Changi Airport', 'Singapore', NULL, 'Singapore', 'South East Asia', 'Asia/Singapore', 8.0, 1.3644, 103.9915, 'N'),
    (4, 'John F. Kennedy International Airport', 'New York', 'USA', 'LAX', 'Los Angeles International Airport', 'Los Angeles', 'CA', 'United States', 'North America', 'America/Los_Angeles', -7.0, 33.9416, -118.4085, 'N'),
    (5, 'Dubai International Airport', 'Dubai', 'UAE', 'AKL', 'Auckland Airport', 'Auckland', NULL, 'New Zealand', 'Tasman', 'Pacific/Auckland', 12.0, -37.0082, 174.7850, 'N');
GO

IF NOT EXISTS (SELECT 1 FROM ref.CarrierMapping)
INSERT INTO ref.CarrierMapping
    (SourceAirlineID, SourceAirlineName, SourceCountry, CarrierCode, CarrierName, AocCountry, CarrierModel, Alliance, HubStation)
VALUES
    (1, 'Air India', 'India', 'SX', 'Southern Cross Airways', 'Australia', 'Full Service', 'Skyward', 'SYD'),
    (2, 'British Airways', 'UK', 'LC', 'Lion City Airways', 'Singapore', 'Full Service', 'Skyward', 'SIN'),
    (3, 'Emirates', 'UAE', 'KP', 'Kiwi Pacific Airlines', 'New Zealand', 'Full Service', 'Unaligned', 'AKL'),
    (4, 'Delta Airlines', 'USA', 'PS', 'Pacific States Airlines', 'United States', 'Full Service', 'Meridian Sky', 'LAX'),
    (5, 'IndiGo', 'India', 'BM', 'Boomerang Air', 'Australia', 'Low Cost', 'Unaligned', 'MEL');
GO

IF NOT EXISTS (SELECT 1 FROM ref.RouteDistance)
INSERT INTO ref.RouteDistance
    (RouteCode, OriginIata, DestinationIata, SectorType, DistanceKm, ExpectedBlockHours, MinAcceptableBlockHours, MaxAcceptableBlockHours)
VALUES
    ('AKL-LAX', 'AKL', 'LAX', 'Long Haul', 10487.0, 13.86, 11.78, 17.32),
    ('AKL-MEL', 'AKL', 'MEL', 'Tasman', 2637.0, 4.05, 3.44, 5.06),
    ('AKL-SYD', 'AKL', 'SYD', 'Tasman', 2159.0, 3.45, 2.93, 4.31),
    ('LAX-AKL', 'LAX', 'AKL', 'Long Haul', 10487.0, 13.86, 11.78, 17.32),
    ('LAX-MEL', 'LAX', 'MEL', 'Long Haul', 12758.0, 16.70, 14.19, 20.88),
    ('LAX-SIN', 'LAX', 'SIN', 'Long Haul', 14101.0, 18.38, 15.62, 22.98),
    ('MEL-AKL', 'MEL', 'AKL', 'Tasman', 2637.0, 4.05, 3.44, 5.06),
    ('MEL-LAX', 'MEL', 'LAX', 'Long Haul', 12758.0, 16.70, 14.19, 20.88),
    ('MEL-SYD', 'MEL', 'SYD', 'Domestic', 706.0, 1.63, 1.39, 2.04),
    ('SIN-AKL', 'SIN', 'AKL', 'Long Haul', 8409.0, 11.26, 9.57, 14.08),
    ('SIN-MEL', 'SIN', 'MEL', 'Long Haul', 6034.0, 8.29, 7.05, 10.36),
    ('SIN-SYD', 'SIN', 'SYD', 'Long Haul', 6294.0, 8.62, 7.33, 10.78),
    ('SYD-LAX', 'SYD', 'LAX', 'Long Haul', 12061.0, 15.83, 13.46, 19.79),
    ('SYD-MEL', 'SYD', 'MEL', 'Domestic', 706.0, 1.63, 1.39, 2.04),
    ('SYD-SIN', 'SYD', 'SIN', 'Long Haul', 6294.0, 8.62, 7.33, 10.78);
GO

IF NOT EXISTS (SELECT 1 FROM ref.FrequentFlyerTier)
INSERT INTO ref.FrequentFlyerTier
    (SourceStatus, TierName, TierRank, StatusCreditsRequired, LoungeAccess, PointsMultiplier, Notes)
VALUES
    ('Gold', 'Gold', 2, 700, 'Y', 1.50, 'Lounge access and priority boarding'),
    ('None', 'No Status', 0, 0, 'N', 1.00, 'Literal string None in the source, not a NULL'),
    ('Platinum', 'Platinum', 3, 1400, 'Y', 2.00, 'Lounge access, guaranteed seat, upgrade priority'),
    ('Silver', 'Silver', 1, 300, 'N', 1.25, 'Priority check in');
GO
