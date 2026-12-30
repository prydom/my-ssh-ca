{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.my-ssh-ca;
in
{
  options.services.my-ssh-ca = {
    enable = lib.mkEnableOption "trusting the my-ssh-ca host certificate authorities";

    trustPatterns = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = ''
        Hostname patterns to trust for host certificates signed by the CA keys
        in this flake. This option has no production default and must be set
        by the downstream consumer when the module is enabled.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.trustPatterns != [ ];
        message = "services.my-ssh-ca.trustPatterns must be non-empty when services.my-ssh-ca.enable is true";
      }
    ];

    programs.ssh.knownHostsFiles = [
      (self.lib.mkKnownHosts pkgs cfg.trustPatterns)
    ];
  };
}
