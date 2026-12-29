import Config

# This package never actually sends mail - it exists only so Dependabot
# tracks swoosh's own version in isolation and Jellyfish has real
# compiled code to diff. Swoosh.Application otherwise calls
# Swoosh.ApiClient.init/0 at boot, which defaults to
# Swoosh.ApiClient.Hackney and requires :hackney as a dependency; with
# none configured here, the release crashes on every boot before any
# appup/hot-upgrade logic ever runs. api_client: false is documented in
# swoosh's own README for exactly this case (Local/Test/SMTP adapters
# that need no API client).
config :swoosh, :api_client, false
