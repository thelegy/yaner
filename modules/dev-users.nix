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
      ports = {
        jan-dev1 = 43801;
        jan-dev2 = 43802;
        jan-dev3 = 43803;
        jan-dev4 = 43804;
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
          pkgs.nodejs
        ];
      }) ports;

      networking.nftables.firewall.rules.jan-dev-t3 = {
        from = [ "tailscale" ];
        to = [ "fw" ];
        allowedTCPPorts = lib.attrValues ports;
      };
    }
  );
}
