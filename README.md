# ofp-api

JSON API for the [online server browser](https://files.ofpisnotdead.com/files/browser/). `GET /<ip>:<port>` sends a GameSpy `\status\` query to the game server's query port (`port + 1`) and returns the answer as JSON. `?timeout=` sets the wait in seconds (0.1 to 5, default 2).

Only servers on the master server list are queried; the list is read from `MASTER_SERVERS_URL` (default `https://master.ofpisnotdead.com/servers.txt`) and cached for a minute. Anything else gets `400 {"error": "unknown server"}`. `GET /healthz` returns `ok`.

## Development

```
bundle exec rake                       # rubocop and tests
bundle exec puma -C config/puma.rb     # http://localhost:8080
```

## Docker

Every push to `master` builds `ghcr.io/ofpisnotdead-com/ofp-api` (tags `latest` and `sha-<commit>`).

```
docker run -p 8080:8080 ghcr.io/ofpisnotdead-com/ofp-api
```

`PORT` (default 8080) and `PUMA_THREADS` (default 16) can be set in the environment.
