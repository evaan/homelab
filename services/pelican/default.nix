{ config, pkgs, ... }:

{
  services.pelican-panel = {
    enable = true;
    domain = "https://pelican.home.evaan.dev";
    stateDir = "/var/lib/pelican-panel";
    secretEnvironmentFile = "/var/lib/secrets/pelican-panel.env";

    # HTTPS terminates on cerberus; this Caddy instance only serves PHP.
    port = 8081;
    caddy.domain = "http://:8081";
    openFirewall = false;
    environment = {
      APP_TIMEZONE = config.time.timeZone;
      TRUSTED_PROXIES = "192.168.7.4";
    };
  };

  services.caddy = {
    openFirewall = false;
    virtualHosts."http://:8081".listenAddresses = [ "192.168.7.2" ];
    globalConfig = ''
      servers {
        trusted_proxies static 192.168.7.4
        trusted_proxies_strict
      }
    '';
  };

  services.pelican-wings = {
    enable = true;
    domain = "node.pelican.home.evaan.dev";
    apiPort = 8080;
    openFirewall = false;
    secretConfigurationFile = "/var/lib/secrets/pelican-wings.yml";
    configuration = {
      remote = "https://pelican.home.evaan.dev";
      ignore_panel_config_updates = true;
      api = {
        host = "192.168.7.2";
        ssl.enabled = false;
        trusted_proxies = [ "192.168.7.4" ];
      };
      system = {
        username = "pelican-wings";
        timezone = config.time.timeZone;
        sftp = {
          bind_address = "192.168.7.2";
          bind_port = 2022;
        };
      };
    };
  };

  users.users.pelican-wings = {
    isSystemUser = true;
    group = "pelican-wings";
  };
  users.groups.pelican-wings = { };

  systemd.tmpfiles.rules = [
    "d /var/lib/secrets 0700 root root -"
  ];

  systemd.services = {
    pelican-panel-key = {
      description = "Create the persistent Pelican Panel encryption key";
      before = [ "pelican-setup.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
      };
      script = ''
        if [ ! -e /var/lib/secrets/pelican-panel.env ]; then
          key="$(${pkgs.openssl}/bin/openssl rand -base64 32)"
          printf 'APP_KEY=base64:%s\n' "$key" > /var/lib/secrets/pelican-panel.env
        fi
      '';
    };

    pelican-setup = {
      requires = [ "pelican-panel-key.service" ];
      after = [ "pelican-panel-key.service" ];
    };

    pelican-wings = {
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      # Enrollment credentials come from the panel after its first boot.
      unitConfig.ConditionPathExists = "/var/lib/secrets/pelican-wings.yml";
      serviceConfig.UMask = "0077";
    };
  };
}
