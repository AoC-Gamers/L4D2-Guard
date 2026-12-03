CREATE TABLE IF NOT EXISTS guard_events (
    event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    server_id VARCHAR(128) NOT NULL,
    instance_id VARCHAR(128) NOT NULL,
    occurred_at BIGINT NOT NULL,
    server_tick INTEGER NOT NULL,
    map_name VARCHAR(260) NOT NULL,
    account_id BIGINT,
    steamid64 VARCHAR(20),
    detector VARCHAR(50) NOT NULL,
    action_type VARCHAR(32) NOT NULL,
    detection_count INTEGER,
    weapon VARCHAR(72),
    signals INTEGER,
    headshot BOOLEAN,
    angle_delta DOUBLE,
    total_delta DOUBLE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
