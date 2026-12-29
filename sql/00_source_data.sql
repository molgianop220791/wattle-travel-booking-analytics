/*==============================================================================
  00  Source tables and data
  Synthetic training data, published with permission of the training provider.
  Run once in an empty database. Values are never edited after loading:
  every correction happens in the views.
==============================================================================*/

CREATE TABLE dbo.Airports (
    AirportID  int           NOT NULL CONSTRAINT PK_Airports PRIMARY KEY,
    Name       varchar(100)  NOT NULL,
    Location   varchar(100)  NOT NULL,
    Country    varchar(50)   NOT NULL
);

INSERT INTO dbo.Airports (AirportID, Name, Location, Country)
VALUES
    (1, 'Indira Gandhi International Airport', 'Delhi', 'India'),
    (2, 'Chhatrapati Shivaji Maharaj International Airport', 'Mumbai', 'India'),
    (3, 'Heathrow Airport', 'London', 'UK'),
    (4, 'John F. Kennedy International Airport', 'New York', 'USA'),
    (5, 'Dubai International Airport', 'Dubai', 'UAE');
GO

CREATE TABLE dbo.Airlines (
    AirlineID  int           NOT NULL CONSTRAINT PK_Airlines PRIMARY KEY,
    Name       varchar(100)  NOT NULL,
    Country    varchar(50)   NOT NULL
);

INSERT INTO dbo.Airlines (AirlineID, Name, Country)
VALUES
    (1, 'Air India', 'India'),
    (2, 'British Airways', 'UK'),
    (3, 'Emirates', 'UAE'),
    (4, 'Delta Airlines', 'USA'),
    (5, 'IndiGo', 'India');
GO

CREATE TABLE dbo.Flights (
    FlightID       int       NOT NULL CONSTRAINT PK_Flights PRIMARY KEY,
    Origin         int       NOT NULL CONSTRAINT FK_Flights_Origin REFERENCES dbo.Airports (AirportID),
    Destination    int       NOT NULL CONSTRAINT FK_Flights_Destination REFERENCES dbo.Airports (AirportID),
    DepartureTime  datetime  NOT NULL,     -- local time at the origin
    ArrivalTime    datetime  NOT NULL,     -- local time at the destination
    AirlineID      int       NOT NULL CONSTRAINT FK_Flights_Airline REFERENCES dbo.Airlines (AirlineID)
);

INSERT INTO dbo.Flights (FlightID, Origin, Destination, DepartureTime, ArrivalTime, AirlineID)
VALUES
    (101, 1, 3, '2025-08-01T06:00:00', '2025-08-01T12:00:00', 1),
    (102, 2, 4, '2025-08-02T00:00:00', '2025-08-02T05:00:00', 4),
    (103, 5, 2, '2025-08-03T00:00:00', '2025-08-03T04:00:00', 3),
    (104, 3, 1, '2025-08-04T00:00:00', '2025-08-04T08:00:00', 2),
    (105, 4, 5, '2025-08-05T00:00:00', '2025-08-05T18:00:00', 4),
    (106, 5, 1, '2025-08-06T00:00:00', '2025-08-06T02:00:00', 3),
    (107, 4, 3, '2025-08-07T00:00:00', '2025-08-07T19:07:12', 4),
    (108, 2, 5, '2025-08-08T00:00:00', '2025-08-08T08:00:00', 1),
    (109, 3, 5, '2025-08-09T00:00:00', '2025-08-09T03:00:00', 2),
    (110, 1, 2, '2025-08-10T06:00:00', '2025-08-10T07:00:00', 5),
    (111, 1, 2, '2025-08-11T06:00:00', '2025-08-11T07:48:00', 1),
    (112, 5, 4, '2025-08-12T00:00:00', '2025-08-12T01:00:00', 3),
    (113, 3, 2, '2025-08-13T00:00:00', '2025-08-13T01:00:00', 2),
    (114, 4, 2, '2025-08-14T00:00:00', '2025-08-14T20:00:00', 4),
    (115, 2, 1, '2025-08-15T23:00:00', '2025-08-16T01:30:00', 5),
    (116, 1, 4, '2025-08-16T06:00:00', '2025-08-16T06:30:00', 1);
GO

CREATE TABLE dbo.Passengers (
    PassengerID          int           NOT NULL CONSTRAINT PK_Passengers PRIMARY KEY,
    Name                 varchar(100)  NOT NULL,
    DOB                  date          NOT NULL,
    FrequentFlyerStatus  varchar(50)   NOT NULL
);

INSERT INTO dbo.Passengers (PassengerID, Name, DOB, FrequentFlyerStatus)
VALUES
    (201, 'Aarav Sharma', '1989-04-12', 'Gold'),
    (202, 'Meera Iyer', '1990-09-08', 'Platinum'),
    (203, 'Kabir Joshi', '1991-02-17', 'Gold'),
    (204, 'Ananya Reddy', '1987-11-23', 'Silver'),
    (205, 'Rohan Mehta', '1992-01-03', 'Silver'),
    (206, 'Diya Nair', '1994-06-18', 'None'),
    (207, 'Arjun Kapoor', '1988-03-29', 'Gold'),
    (208, 'Sanya Arora', '1993-08-14', 'Platinum'),
    (209, 'Ishaan Verma', '1995-12-02', 'None'),
    (210, 'Aditi Rao', '1990-07-21', 'Silver'),
    (211, 'Vivaan Malhotra', '1986-05-16', 'Gold'),
    (212, 'Myra Menon', '1996-09-30', 'None'),
    (213, 'Reyansh Shah', '1992-02-11', 'Silver'),
    (214, 'Kiara Desai', '1985-01-25', 'Gold'),
    (215, 'Advait Kulkarni', '1997-04-07', 'None'),
    (216, 'Anika Bose', '1991-10-19', 'Silver'),
    (217, 'Dhruv Sethi', '1984-08-05', 'Gold'),
    (218, 'Tara Pillai', '1998-03-14', 'None'),
    (219, 'Kabir Anand', '1989-12-28', 'Silver'),
    (220, 'Ira Chawla', '1993-06-09', 'Gold'),
    (221, 'Nikhil Chopra', '1983-10-12', 'Platinum'),
    (222, 'Riya Bhatia', '1999-02-04', 'None'),
    (223, 'Yash Malhotra', '1987-07-17', 'Silver'),
    (224, 'Sara Thomas', '1995-11-06', 'None'),
    (225, 'Neil Fernandes', '2000-05-23', 'Platinum');
GO

CREATE TABLE dbo.Tickets (
    TicketID     int            NOT NULL CONSTRAINT PK_Tickets PRIMARY KEY,
    PassengerID  int            NOT NULL CONSTRAINT FK_Tickets_Passenger REFERENCES dbo.Passengers (PassengerID),
    FlightID     int            NOT NULL CONSTRAINT FK_Tickets_Flight REFERENCES dbo.Flights (FlightID),
    Price        decimal(10,2)  NOT NULL
);

INSERT INTO dbo.Tickets (TicketID, PassengerID, FlightID, Price)
VALUES
    (301, 201, 101, 6500.00),
    (302, 201, 101, 5900.00),
    (303, 205, 101, 7000.00),
    (304, 206, 101, 7500.00),
    (305, 207, 101, 7600.00),
    (306, 208, 101, 8000.00),
    (307, 202, 102, 7200.00),
    (308, 202, 102, 9900.00),
    (309, 209, 102, 4500.00),
    (310, 210, 102, 4800.00),
    (311, 211, 102, 5000.00),
    (312, 212, 102, 6000.00),
    (313, 203, 103, 8500.00),
    (314, 203, 103, 10400.00),
    (315, 213, 103, 7200.00),
    (316, 214, 103, 7800.00),
    (317, 215, 103, 8200.00),
    (318, 216, 103, 9000.00),
    (319, 204, 104, 9200.00),
    (320, 204, 104, 6800.00),
    (321, 217, 104, 4700.00),
    (322, 218, 104, 4000.00),
    (323, 219, 104, 4500.00),
    (324, 220, 104, 5200.00),
    (325, 201, 105, 5200.00),
    (326, 221, 105, 9500.00),
    (327, 222, 105, 5000.00),
    (328, 223, 105, 5000.00),
    (329, 224, 105, 4900.00),
    (330, 205, 106, 6600.00),
    (331, 206, 106, 6600.00),
    (332, 207, 106, 6600.00),
    (333, 208, 106, 9600.00),
    (334, 225, 106, 2900.00),
    (335, 202, 107, 6200.00),
    (336, 202, 107, 3600.00),
    (337, 209, 107, 5200.00),
    (338, 210, 107, 5600.00),
    (339, 211, 107, 6000.00),
    (340, 203, 108, 5800.00),
    (341, 212, 108, 5000.00),
    (342, 213, 108, 5500.00),
    (343, 214, 108, 5800.00),
    (344, 215, 108, 6800.00),
    (345, 204, 109, 4700.00),
    (346, 216, 109, 8000.00),
    (347, 217, 109, 8000.00),
    (348, 218, 109, 8200.00),
    (349, 219, 109, 8400.00),
    (350, 220, 110, 6000.00),
    (351, 221, 110, 9400.00),
    (352, 222, 110, 6000.00),
    (353, 223, 110, 5500.00),
    (354, 224, 110, 5600.00);
GO
