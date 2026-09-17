{
  flake.modules.nixos.deps = { config, ... }: {
    sops.secrets."meilisearch/masterKey" = { };
    services.meilisearch.masterKeyFile = config.sops.secrets."meilisearch/masterKey".path;
  };
}
