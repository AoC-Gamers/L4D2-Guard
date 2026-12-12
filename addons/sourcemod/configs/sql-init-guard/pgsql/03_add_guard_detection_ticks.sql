ALTER TABLE public.guard_detections
    ADD COLUMN IF NOT EXISTS server_tick INTEGER,
    ADD COLUMN IF NOT EXISTS demo_tick INTEGER;
