# my-ssh-ca

To assist automation of SSH host key rotation I'm publishing two SSH CAs.
I intend to primarily consume these keys as a flake input.

## Layout

- `ca/host-ca-legacy.pub` - ECDSA NIST P-384 public key. Used to support older OpenSSH clients.
- `ca/host-ca-pqc.pub` - hybrid ML-DSA-87/P-384 public key. Only supported by OpenSSH 10.7 and later.
- `flake.nix` - flake outputs
- `modules/ssh-ca.nix` - NixOS module

## Flake outputs

- `lib.mkKnownHostsText` - function taking a list of trust patterns and
  returning the `known_hosts` text with `@cert-authority` lines for both CA
  keys.
- `lib.mkKnownHosts` - function taking `pkgs` and a list of trust patterns and
  returning a `writeText` store file.
- `nixosModules.default` - NixOS module with:
  - `services.my-ssh-ca.enable`
  - `services.my-ssh-ca.trustPatterns`
    - Requires hostname patterns as input; sets `programs.ssh.knownHostsFiles`
    - See ssh_config(5) <https://man.archlinux.org/man/ssh_config.5> for details about the pattern syntax.

Automated testing:
- `checks.<system>.known-hosts` - synthetic-pattern test of the generated
  output.
- `checks.<system>.formatting` - runs `nixfmt --check` on the Nix files.

Example standalone consumer:

```nix
{
  inputs.my-ssh-ca.url = "github:prydom/my-ssh-ca";
  # ...
  imports = [ inputs.my-ssh-ca.nixosModules.default ];
  services.my-ssh-ca = {
    enable = true;
    trustPatterns = [ "*.example.test" "host.example.invalid" ];
  };
}
```

Example direct helper use when combining with extra known_hosts sources:

```nix
programs.ssh.extraConfig = ''
  GlobalKnownHostsFile /etc/ssh/ssh_known_hosts \
    ${inputs.my-ssh-ca.lib.mkKnownHosts pkgs [ "*.example.test" "host.example.invalid" ]} \
    /run/secrets/extra-known-hosts
'';
```
