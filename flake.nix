{
  description = "Public SSH host CA keys";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs { inherit system; }));

      readKey = path: nixpkgs.lib.trim (builtins.readFile path);
      legacyKey = readKey ./ca/host-ca-legacy.pub;
      pqcKey = readKey ./ca/host-ca-pqc.pub;

      mkKnownHostsText =
        trustPatterns:
        nixpkgs.lib.concatStringsSep "\n" (
          nixpkgs.lib.concatMap (key: map (pattern: "@cert-authority ${pattern} ${key}") trustPatterns) [
            legacyKey
            pqcKey
          ]
        )
        + "\n";

      mkKnownHosts =
        pkgs: trustPatterns: pkgs.writeText "my-ssh-ca-known_hosts" (mkKnownHostsText trustPatterns);

      testPatterns = [
        "*.example.test"
        "host.example.invalid"
      ];
    in
    {
      lib = {
        inherit mkKnownHosts mkKnownHostsText;
      };

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);

      nixosModules.default = import ./modules/ssh-ca.nix { inherit self; };

      checks = forAllSystems (
        pkgs:
        let
          testKnownHosts = mkKnownHosts pkgs testPatterns;
        in
        {
          known-hosts = pkgs.runCommand "check-my-ssh-ca-known-hosts" { } ''
            set -eu
            test "$(grep -c '^@cert-authority ' ${testKnownHosts})" -eq 4
            grep -q '^@cert-authority \*\.example\.test ecdsa-sha2-nistp384 ' ${testKnownHosts}
            grep -q '^@cert-authority host\.example\.invalid ecdsa-sha2-nistp384 ' ${testKnownHosts}
            grep -q '^@cert-authority \*\.example\.test ssh-mldsa87-p384 ' ${testKnownHosts}
            grep -q '^@cert-authority host\.example\.invalid ssh-mldsa87-p384 ' ${testKnownHosts}
            touch $out
          '';
          formatting =
            pkgs.runCommand "check-my-ssh-ca-formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; }
              ''
                nixfmt --check ${./flake.nix} ${./modules/ssh-ca.nix}
                touch $out
              '';
        }
      );
    };
}
