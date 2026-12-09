{ wat, ... }:
{
  flake.nixosModules.janDev = wat.mkModule [ "janDev" ] (
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      ports = {
        jan-dev1 = 43801;
        jan-dev2 = 43802;
        jan-dev3 = 43803;
        jan-dev4 = 43804;
      };
    in
    {
      wat.thelegy.zsh.enable = lib.mkDefault true;

      users.users = lib.mapAttrs (_: _: {
        isNormalUser = true;
        linger = true;
        shell = pkgs.zsh;
        openssh.authorizedKeys.keys = config.users.users.beinke.openssh.authorizedKeys.keys;
        packages = [
          pkgs.direnv
          pkgs.fnm
          pkgs.nodejs
        ];
      }) ports;

      systemd.user.services = lib.mapAttrs' (
        user: port:
        lib.nameValuePair "t3-${user}" {
          description = "T3 Code server for ${user}";
          wantedBy = [ "default.target" ];
          unitConfig.ConditionUser = user;
          startLimitIntervalSec = 0;
          path = [
            pkgs.nodejs
            pkgs.tailscale
          ];
          serviceConfig = {
            MemoryHigh = "60%";
            MemoryMax = "75%";
            MemorySwapMax = "1G";
            Restart = "on-failure";
            RestartSec = "15s";
            WorkingDirectory = "%h";
          };
          script = ''
            if ! host="$(tailscale ip -6)" || [[ -z "$host" ]]; then
              echo 'Waiting for a Tailscale IPv6 address' >&2
              exit 1
            fi
            exec npx --yes t3 serve --host "$host" --port ${toString port}
          '';
        }
      ) ports;

      networking.nftables.firewall.rules.jan-dev-t3 = {
        from = [ "tailscale" ];
        to = [ "fw" ];
        allowedTCPPorts = lib.attrValues ports;
      };
    }
  );
}
