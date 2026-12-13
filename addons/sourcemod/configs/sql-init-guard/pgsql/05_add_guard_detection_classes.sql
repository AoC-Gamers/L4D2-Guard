ALTER TABLE public.guard_detections
    ADD COLUMN IF NOT EXISTS infected_class VARCHAR(16),
    ADD COLUMN IF NOT EXISTS first_infected_class VARCHAR(16);
