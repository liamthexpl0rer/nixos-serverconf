{
  flake.modules.nixos.base = { lib, config, ... }: {
    options.my = {
      # Global domain options
      domain = lib.mkOption {
        type = lib.types.str;
        default = null;
      };
      domain2 = lib.mkOption {
        type = lib.types.str;
        default = null;
      };

      # Global mail options
      mail = lib.mkOption {
        default = null;
        type = lib.types.nullOr (
          lib.types.submodule {
            options = {
              contact = lib.mkOption {
                type = lib.types.str;
                default = "me@example.com";
              };

              # SMTP options
              smtp = lib.mkOption {
                type = lib.types.submodule {
                  options = {
                    username = lib.mkOption { type = lib.types.str; };
                    from_address = lib.mkOption { type = lib.types.str; };
                    from_domain = lib.mkOption { type = lib.types.str; };
                    host = lib.mkOption { type = lib.types.str; };
                    port = lib.mkOption { type = lib.types.int; };
                  };
                };
              };
            };
          }
        );
      };

      # Duplicati options
      duplicati = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Authelia options
      authelia = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
            domain2 = lib.mkOption {
              type = lib.types.str;
              default = null;
            };
            oidcClients = lib.mkOption {
              type = lib.types.listOf (lib.types.attrsOf lib.types.anything);
              default = [ ];
            };
          };
        };
      };

      # Keycloak options
      keycloak = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Headscale options
      headscale = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };

            # OIDC options
            oidc = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  issuer = lib.mkOption { type = lib.types.str; };
                  client_id = lib.mkOption {
                    type = lib.types.str;
                    default = null;
                  };
                };
              };
            };
          };
        };
      };

      # Headplane options
      headplane = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };

            # OIDC options
            oidc = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  issuer = lib.mkOption { type = lib.types.str; };
                  client_id = lib.mkOption {
                    type = lib.types.str;
                    default = null;
                  };
                };
              };
            };
          };
        };
      };

      # Synapse options
      synapse = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
            server_name = lib.mkOption { type = lib.types.str; };

            # OIDC options
            oidc = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  issuer = lib.mkOption { type = lib.types.str; };
                };
              };
            };
          };
        };
      };

      # Murmur options
      murmur = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Radicle options
      radicle.domains = lib.mkOption {
        type = lib.types.submodule {
          options = {
            web = lib.mkOption { type = lib.types.str; };
            p2p = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Vaultwarden options
      vaultwarden = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Send options
      send = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Nextcloud options
      nextcloud = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Onlyoffice options
      onlyoffice = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Owncast options
      owncast = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Dockhand options
      dockhand = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };

    # Default options with reference
    config.my = {
      # SMTP username
      mail.smtp.username = lib.mkDefault "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";

      # Domains
      duplicati.domain = lib.mkDefault "backup.${config.my.domain}";
      authelia = {
        domain = lib.mkDefault "auth.${config.my.domain}";
        domain2 = lib.mkDefault (
          if config.my.domain2 == null then null else "auth.${config.my.domain2}"
        );
      };
      keycloak.domain = lib.mkDefault "auth2.${config.my.domain}";
      headscale.domain = lib.mkDefault "headscale.${config.my.domain}";
      headplane.domain = lib.mkDefault "headplane.${config.my.domain}";
      synapse = {
        domain = lib.mkDefault "chat.${config.my.domain}";
        server_name = lib.mkDefault config.my.domain;
      };
      murmur.domain = lib.mkDefault "voice.${config.my.domain}";
      radicle.domains = {
        web = lib.mkDefault "rad.${config.my.domain}";
        p2p = lib.mkDefault "rad-p2p.${config.my.domain}";
      };
      vaultwarden.domain = lib.mkDefault "vault.${config.my.domain}";
      send.domain = lib.mkDefault "send.${config.my.domain}";
      nextcloud.domain = lib.mkDefault "cloud.${config.my.domain}";
      onlyoffice.domain = lib.mkDefault "office.${config.my.domain}";
      owncast.domain = lib.mkDefault "live.${config.my.domain}";
      dockhand.domain = lib.mkDefault "dockhand.${config.my.domain}";

      # OIDC Issuer
      synapse.oidc.issuer = lib.mkDefault "https://${config.my.authentik.domain}/application/o/matrix";
      headscale.oidc.issuer = lib.mkDefault "https://${config.my.authentik.domain}/application/o/headscale/";
      headplane.oidc.issuer = lib.mkDefault "https://${config.my.authentik.domain}/application/o/headplane/";
    };
  };
}
