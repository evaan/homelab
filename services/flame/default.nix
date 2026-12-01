{ config, ... }:

{
  virtualisation.oci-containers.containers.flame = {
    image = "pawelmalak/flame:latest";
    labels."dev.vigil.enable" = "true";
    environment = {
      TZ = config.time.timeZone;
    };
    environmentFiles = [ "/var/lib/secrets/flame.env" ];
    volumes = [
      "flame-data:/app/data"
    ];
    ports = [ "192.168.7.2:5005:5005" ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/secrets 0700 root root -"
  ];
}
