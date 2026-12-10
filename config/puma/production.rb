# Puma configuration for production (Docker image).
# Loaded by bin/docker-entrypoint via `puma -C config/puma/production.rb`.
# Development and test keep using config/puma.rb.

# Single process (no cluster workers): the app is mostly I/O-bound, threads are enough.
# Keep the database pool (config/database.yml) >= max threads.
min_threads = ENV.fetch("RAILS_MIN_THREADS", 2).to_i
max_threads = ENV.fetch("RAILS_MAX_THREADS", 6).to_i
threads min_threads, max_threads

port ENV.fetch("PORT", 3000)

# Always run the Solid Queue supervisor inside Puma (jobs + recurring tasks).
plugin :solid_queue

pidfile ENV["PIDFILE"] if ENV["PIDFILE"]
