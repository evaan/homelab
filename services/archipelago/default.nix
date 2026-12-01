{ config, lib, pkgs, ... }:

let
  webhostConfig = (pkgs.formats.yaml { }).generate "archipelago-config.yaml" {
    PORT = 8082;
    HOST_ADDRESS = "192.168.7.2";
    GAME_PORTS = [ "38281-38300" ];
    GENERATORS = 2;
    HOSTERS = 2;
    SESSION_COOKIE_SECURE = true;
    PREFERRED_URL_SCHEME = "https";
    PONY = {
      provider = "sqlite";
      filename = "/data/ap.db3";
      create_db = true;
    };
  };
  iptables = "${config.networking.firewall.package}/bin/iptables";
in
{
  virtualisation.oci-containers.containers.archipelago = {
    image = "ghcr.io/archipelagomw/archipelago:0.6.8";
    labels."dev.vigil.enable" = "true";
    environment = {
      SKIP_REQUIREMENTS_UPDATE = "true";
      TZ = config.time.timeZone;
    };
    cmd = [ "--config_override" "/run/secrets/archipelago.yaml" ];
    volumes = [
      "archipelago-data:/data"
      "archipelago-logs:/app/logs"
      "archipelago-uploads:/app/uploads"
      "${webhostConfig}:/app/config.yaml:ro"
      "/var/lib/secrets/archipelago.yaml:/run/secrets/archipelago.yaml:ro"
    ];
    # Room servers select ports dynamically; use the host firewall for access control.
    extraOptions = [ "--network=host" ];
  };

  # The web UI is restricted to cerberus by modules/caddy-backends.nix.
  # Game clients connect directly to sotetseg, not through the HTTPS proxy.
  networking.firewall.extraCommands = lib.concatMapStringsSep "\n" (network: ''
    ${iptables} -w -A nixos-fw -s ${network} -d 192.168.7.2 \
      -p tcp --dport 38281:38300 -j nixos-fw-accept
  '') [ "192.168.7.0/24" "100.64.0.0/10" ];

  systemd.tmpfiles.rules = [
    "d /var/lib/secrets 0700 root root -"
  ];

  systemd.services = {
    archipelago-key = {
      description = "Create the persistent Archipelago session key";
      before = [ "docker-archipelago.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
      };
      script = ''
        if [ ! -e /var/lib/secrets/archipelago.yaml ]; then
          key="$(${pkgs.openssl}/bin/openssl rand -hex 32)"
          printf 'SECRET_KEY: "%s"\n' "$key" > /var/lib/secrets/archipelago.yaml
        fi
      '';
    };

    docker-archipelago = {
      requires = [ "archipelago-key.service" ];
      after = [ "archipelago-key.service" ];
    };
  };
}
