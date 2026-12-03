CREATE TABLE IF NOT EXISTS guard_aim_samples (
    event_id BIGINT NOT NULL,
    sample_number INTEGER NOT NULL CHECK (sample_number IN (1, 2)),
    target_type VARCHAR(16) NOT NULL,
    player_x DOUBLE PRECISION NOT NULL,
    player_y DOUBLE PRECISION NOT NULL,
    player_z DOUBLE PRECISION NOT NULL,
    target_x DOUBLE PRECISION NOT NULL,
    target_y DOUBLE PRECISION NOT NULL,
    target_z DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (event_id, sample_number),
    FOREIGN KEY (event_id) REFERENCES guard_events (event_id) ON DELETE CASCADE
);
