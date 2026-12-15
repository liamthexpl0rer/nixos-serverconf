{
  flake.modules.nixos.base = { inputs, ... }: {
    imports = [
      inputs.sops-nix.nixosModules.sops
    ];

    # This will add secrets.yml to the nix store
    # You can avoid this by adding a string to the full path instead, i.e.
    # sops.defaultSopsFile = "/root/.sops/secrets/example.yaml";
    sops.defaultSopsFile = ./_secrets.yaml;

    # This is using an age key that is expected to already be in the filesystem
    sops.age.keyFile = "/var/lib/sops-nix/keys.txt";

    # This will generate a new key if the key specified above does not exist
    sops.age.generateKey = true;
  };
}
