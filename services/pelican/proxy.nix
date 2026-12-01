{ config, pkgs, ... }:

{
  # The node hostname resolves to cerberus for HTTPS. Forward SFTP as well,
  # so the panel's advertised node hostname works for SFTP clients.
  systemd.sockets.pelican-sftp = {
    description = "Pelican Wings SFTP proxy socket";
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "192.168.7.4:2022";
      FreeBind = true;
    };
  };

  systemd.services.pelican-sftp = {
    description = "Proxy Pelican Wings SFTP to sotetseg";
    requires = [ "pelican-sftp.socket" ];
    after = [ "pelican-sftp.socket" ];
    serviceConfig = {
      ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 192.168.7.2:2022";
      DynamicUser = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
    };
  };

  # Match the private HTTPS sites: LAN and Tailscale only.
  networking.firewall.extraCommands = ''
    ${config.networking.firewall.package}/bin/iptables -w -A nixos-fw \
      -s 192.168.7.0/24 -d 192.168.7.4 -p tcp --dport 2022 -j nixos-fw-accept
    ${config.networking.firewall.package}/bin/iptables -w -A nixos-fw \
      -s 100.64.0.0/10 -d 192.168.7.4 -p tcp --dport 2022 -j nixos-fw-accept
  '';
}
