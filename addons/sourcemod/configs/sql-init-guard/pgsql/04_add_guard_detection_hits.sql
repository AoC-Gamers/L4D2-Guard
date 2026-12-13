ALTER TABLE public.guard_detections
    ADD COLUMN IF NOT EXISTS hit_count INTEGER,
    ADD COLUMN IF NOT EXISTS hitgroups TEXT;
