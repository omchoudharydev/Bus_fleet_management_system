-- Bus Fleet Management System
-- MySQL database schema
-- Based on BFMS_Data_Dictionary.pdf

CREATE DATABASE IF NOT EXISTS bus_fleet_management
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bus_fleet_management;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS ticket_cancellations;
DROP TABLE IF EXISTS trip_cancellations;
DROP TABLE IF EXISTS ticket_seats;
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS income_reports;
DROP TABLE IF EXISTS trip_assignments;
DROP TABLE IF EXISTS route_stops;
DROP TABLE IF EXISTS passengers;
DROP TABLE IF EXISTS drivers;
DROP TABLE IF EXISTS routes;
DROP TABLE IF EXISTS buses;
DROP TABLE IF EXISTS system_settings;
DROP TABLE IF EXISTS users;

SET FOREIGN_KEY_CHECKS = 1;

-- 1. Users & Authentication
CREATE TABLE users (
    user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    role ENUM('admin', 'driver', 'passenger') NOT NULL,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(15),
    remember_me BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Buses / Fleet
CREATE TABLE buses (
    bus_id VARCHAR(15) PRIMARY KEY,
    number VARCHAR(15) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    type ENUM(
        'AC Seater',
        'Non-AC Seater',
        'Sleeper',
        'AC Sleeper',
        'AC-Non-AC Sleeper',
        'Luxury Coach',
        'Mini Bus',
        'Electric Bus',
        'Volvo',
        'Other'
    ) NOT NULL,
    capacity INT UNSIGNED NOT NULL,
    status ENUM('Available', 'Running', 'Maintenance') NOT NULL DEFAULT 'Available',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3. Routes
CREATE TABLE routes (
    route_id VARCHAR(15) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    start_point VARCHAR(100) NOT NULL,
    end_point VARCHAR(100) NOT NULL,
    distance_km DECIMAL(6,1) NOT NULL,
    status ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4. Route Stops
CREATE TABLE route_stops (
    stop_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    route_id VARCHAR(15) NOT NULL,
    stop_name VARCHAR(100) NOT NULL,
    stop_order INT UNSIGNED NOT NULL,
    CONSTRAINT fk_route_stops_route
        FOREIGN KEY (route_id) REFERENCES routes(route_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    UNIQUE KEY uq_route_stop_order (route_id, stop_order)
) ENGINE=InnoDB;

-- 5. Drivers
CREATE TABLE drivers (
    driver_id VARCHAR(15) PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15),
    email VARCHAR(150),
    age INT UNSIGNED,
    gender ENUM('Male', 'Female', 'Other'),
    address VARCHAR(255),
    experience VARCHAR(30),
    license VARCHAR(30) NOT NULL UNIQUE,
    assigned_bus_id VARCHAR(15) NULL,
    status ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_drivers_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_drivers_bus
        FOREIGN KEY (assigned_bus_id) REFERENCES buses(bus_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 6. Passengers
CREATE TABLE passengers (
    passenger_id VARCHAR(15) PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    age INT UNSIGNED,
    gender ENUM('Male', 'Female', 'Other'),
    phone VARCHAR(15),
    email VARCHAR(150),
    city VARCHAR(100),
    status ENUM('Active', 'Blocked') NOT NULL DEFAULT 'Active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_passengers_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 7. Bus Assignment / Trip
CREATE TABLE trip_assignments (
    assignment_id VARCHAR(15) PRIMARY KEY,
    bus_id VARCHAR(15) NOT NULL,
    route_id VARCHAR(15) NOT NULL,
    driver_id VARCHAR(15) NULL,
    scheduled_date DATE NOT NULL,
    scheduled_time TIME NOT NULL,
    passengers INT UNSIGNED NOT NULL DEFAULT 0,
    status ENUM(
        'Available for Driver',
        'Running',
        'Upcoming',
        'Completed',
        'Cancelled'
    ) NOT NULL DEFAULT 'Available for Driver',
    cancel_reason VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trip_assignments_bus
        FOREIGN KEY (bus_id) REFERENCES buses(bus_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_trip_assignments_route
        FOREIGN KEY (route_id) REFERENCES routes(route_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_trip_assignments_driver
        FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 8. Tickets / Bookings
CREATE TABLE tickets (
    ticket_id VARCHAR(15) PRIMARY KEY,
    passenger_id VARCHAR(15) NOT NULL,
    bus_id VARCHAR(15) NOT NULL,
    route_id VARCHAR(15) NOT NULL,
    assignment_id VARCHAR(15) NOT NULL,
    journey_date DATE NOT NULL,
    journey_time TIME NOT NULL,
    fare DECIMAL(10,2) NOT NULL,
    payment_method ENUM('UPI', 'Card', 'Cash') NOT NULL,
    status ENUM(
        'Confirmed',
        'Completed',
        'Cancelled',
        'Booked',
        'Sold',
        'Pending'
    ) NOT NULL DEFAULT 'Booked',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tickets_passenger
        FOREIGN KEY (passenger_id) REFERENCES passengers(passenger_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_tickets_bus
        FOREIGN KEY (bus_id) REFERENCES buses(bus_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_tickets_route
        FOREIGN KEY (route_id) REFERENCES routes(route_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_tickets_assignment
        FOREIGN KEY (assignment_id) REFERENCES trip_assignments(assignment_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 9. Ticket Seats
CREATE TABLE ticket_seats (
    ticket_seat_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ticket_id VARCHAR(15) NOT NULL,
    seat_code VARCHAR(10) NOT NULL,
    CONSTRAINT fk_ticket_seats_ticket
        FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    UNIQUE KEY uq_ticket_seat (ticket_id, seat_code)
) ENGINE=InnoDB;

-- 10. Ticket Cancellations
CREATE TABLE ticket_cancellations (
    ticket_id VARCHAR(15) PRIMARY KEY,
    reason VARCHAR(255) NOT NULL,
    cancelled_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ticket_cancellations_ticket
        FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 11. Trip Cancellations
CREATE TABLE trip_cancellations (
    assignment_id VARCHAR(15) PRIMARY KEY,
    reason VARCHAR(255) NOT NULL,
    cancelled_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trip_cancellations_assignment
        FOREIGN KEY (assignment_id) REFERENCES trip_assignments(assignment_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 12. Income Reports
-- This is a derived/aggregate reporting table.
CREATE TABLE income_reports (
    report_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    bus_id VARCHAR(15) NOT NULL,
    route_id VARCHAR(15) NOT NULL,
    ticket_revenue DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    driver_share DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    admin_share DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    period DATE NOT NULL,
    performance ENUM('Excellent', 'Good', 'Average') NULL,
    CONSTRAINT fk_income_reports_bus
        FOREIGN KEY (bus_id) REFERENCES buses(bus_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_income_reports_route
        FOREIGN KEY (route_id) REFERENCES routes(route_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 13. System Settings
CREATE TABLE system_settings (
    setting_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    notification_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    booking_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    payment_enabled BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

-- Default system settings row
INSERT INTO system_settings
    (notification_enabled, booking_enabled, payment_enabled)
VALUES
    (TRUE, TRUE, TRUE);
