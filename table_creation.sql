DROP DATABASE MUSICDATASET;
CREATE DATABASE IF NOT EXISTS MUSICDATASET;
USE MUSICDATASET;

-- Users Table (1M rows)
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    age INT,
    country VARCHAR(100)
);

-- Tracks Table (1M rows)
CREATE TABLE tracks (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(100),
    artist VARCHAR(50),
    duration INT -- in seconds
);

-- Listen History Table (10M rows)
CREATE TABLE listen_history (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    track_id INT,
    listen_time INT, -- Time listened in seconds
    listen_date DATETIME
);