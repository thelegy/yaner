{ wat, ... }:
{
  flake.nixosModules.devUsers = wat.mkModule [ "devUsers" ] (
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.networking) fqdn;
      ports = {
        jan-dev1 = 43801;
        jan-dev2 = 43802;
        jan-dev3 = 43803;
        jan-dev4 = 43804;
      };
      backendPorts = ports // {
        beinke = 43800;
      };
    in
    {
      wat.thelegy.zsh.enable = lib.mkDefault true;
      programs.nix-ld.enable = true;

      users.users = lib.mapAttrs (_: _: {
        isNormalUser = true;
        linger = true;
        shell = pkgs.zsh;
        openssh.authorizedKeys.keys = config.users.users.beinke.openssh.authorizedKeys.keys;
        packages = [
          pkgs.direnv
          pkgs.fnm
          pkgs.github-cli
          pkgs.nodejs
          pkgs.tmux
          pkgs.uv
        ];
      }) ports;

      wat.thelegy.traefik.dynamicConfigs.dev-users.http = {
        middlewares.dev-users-private.ipAllowList.sourceRange =
          config.networking.nftables.firewall.zones.tailscale-range.ipv6Addresses
          ++ [
            "127.0.0.0/8"
            "::1/128"
          ];
        # T3 signs WebSocket upgrades against the HTTPS URL.
        middlewares.dev-users-https.headers.customRequestHeaders.X-Forwarded-Proto = "https";

        services = lib.mapAttrs (_: port: {
          loadBalancer.servers = [ { url = "http://127.0.0.1:${toString port}"; } ];
        }) backendPorts;

        routers = lib.mapAttrs (user: _: {
          rule = "Host(`t3-${lib.removePrefix "jan-" user}.${fqdn}`)";
          middlewares = [
            "dev-users-private@file"
            "dev-users-https@file"
          ];
          service = user;
          tls.certResolver = "letsencrypt";
          tls.domains = [ { main = "*.${fqdn}"; } ];
        }) backendPorts;
      };
    }
  );
}
