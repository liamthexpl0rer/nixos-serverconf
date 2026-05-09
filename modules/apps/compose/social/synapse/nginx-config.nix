{
  flake.nixos.modules.synapse = { pkgs, config, lib, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # NGINX configuration
        "synapse/domain" = { };
      };
      templates."docker-synapse/nginx.conf".content = ''
        server {
            location /.well-known/matrix/server {
                access_log off;
                add_header Access-Control-Allow-Origin *;
                default_type application/json;
                return 200 '{"m.server": "${config.sops.placeholder."synapse/domain"}:443"}';
            }

            location /.well-known/matrix/client {
                access_log off;
                add_header Access-Control-Allow-Origin *;
                default_type application/json;
                return 200 '{
        	   "m.homeserver": {
        		"base_url": "https://${config.sops.placeholder."synapse/domain"}"
        	   },
        	}';
            }
        }
      '';
    };
  };
}