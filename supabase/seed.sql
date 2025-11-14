-- Seed file for local Supabase development
-- This file is run after migrations when using `supabase db reset`

-- Create a default queue for getting started quickly
SELECT absurd.create_queue('default');

-- Optional: Create additional queues for different workload types
-- SELECT absurd.create_queue('high-priority');
-- SELECT absurd.create_queue('background');
-- SELECT absurd.create_queue('scheduled');
