# Pelican on sotetseg

Panel and Wings run natively on sotetseg. The panel module provisions its own
local MariaDB database and Redis Unix socket; the existing Docker PostgreSQL and
Redis services are unchanged. Panel plugins are not supported by the NixOS module.

## First deployment

1. Make both `pelican.home.evaan.dev` and `node.pelican.home.evaan.dev` resolve to
   **192.168.7.4** for LAN/Tailscale clients (DNS-only, not Cloudflare-proxied).
   Both names need to be covered by your DNS configuration, including the nested
   `node.pelican` name. HTTPS certificates use cerberus's existing Cloudflare
   DNS-01 credentials.
2. Rebuild **sotetseg and cerberus**. Sotetseg runs the services; cerberus provides
   HTTPS and proxies SFTP port 2022. Backend ports 8080, 8081 and 2022 on sotetseg
   only accept remote connections from cerberus.
3. On sotetseg, create the initial panel administrator:

   ```sh
   sudo pelican-artisan p:user:make --admin
   ```

4. Open <https://pelican.home.evaan.dev> and create a node named `sotetseg`:

   - FQDN: `node.pelican.home.evaan.dev`
   - Communicate over SSL: **yes**
   - Behind a reverse proxy: **yes**
   - Daemon/API port (public): **443**
   - SFTP port: **2022**
   - Server data directory: `/var/lib/pelican/volumes`
   - Set memory/disk limits to suit sotetseg's available resources.

5. From the node's generated configuration, copy **only** `uuid`, `token_id` and
   `token` into `/var/lib/secrets/pelican-wings.yml` on sotetseg:

   ```sh
   sudo install -m 0600 /dev/null /var/lib/secrets/pelican-wings.yml
   sudoedit /var/lib/secrets/pelican-wings.yml
   ```

   ```yaml
   uuid: YOUR_NODE_UUID
   token_id: YOUR_TOKEN_ID
   token: YOUR_TOKEN
   ```

   Do not copy the whole generated configuration: local API port 8080 and
   plaintext HTTP behind cerberus are already configured declaratively.
   Wings is deliberately skipped until this credentials file exists.

   ```sh
   sudo systemctl start pelican-wings
   sudo systemctl status pelican-wings
   ```

6. Add game-server allocations using **192.168.7.2**, not cerberus's address.
   Game traffic goes directly to sotetseg; it is not carried by the HTTPS or SFTP
   proxies. No game-port ranges or router port forwards are added here.

## Persistent data and secrets

- Panel: `/var/lib/pelican-panel`, plus its native MariaDB and Redis state.
- Wings/game servers: `/var/lib/pelican`.
- Panel encryption key: `/var/lib/secrets/pelican-panel.env`, generated once at
  first startup with mode 0600. Back it up with the database; do not regenerate
  it on rebuilds.
- Wings enrollment: `/var/lib/secrets/pelican-wings.yml`, root-only.
- Generated Wings configuration: `/etc/pelican/config.yml`; edit Nix or the
  enrollment file instead, then restart `pelican-wings`.

Both websites and SFTP are LAN/Tailscale-only, like the other `home.evaan.dev`
services. HTTPS clients and Wings must be able to resolve and reach both names.
