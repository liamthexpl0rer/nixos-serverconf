{
  flake.modules.nixos.keycloak = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      # SMTP mail
      "mail/smtp/password" = { };
    };

    services.keycloak.runtime = {
      realms = {
        master = {
          display_name = "Keycloak";

          # SMTP settings
          smtp_server ={
            host = config.my.mail.smtp.host;
            from = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
            auth = {
              username = config.my.mail.smtp.username;
              passwordFile = config.sops.secrets."mail/smtp/password".path;
            };
          };

          # WebAuthn policy settings
          web_authn_policy = {
            relying_party_id = config.my.keycloak.domain;
            signature_algorithms = [
              "ES256"
              "RS256"
            ];
            discoverable_credential = "preferred";
            user_verification_requirement = "preferred";
            avoid_same_authenticator_register = true;
          };
          web_authn_passwordless_policy = {
            relying_party_id = config.my.keycloak.domain;
            signature_algorithms = [
              "ES256"
              "RS256"
            ];
            discoverable_credential = "required";
            user_verification_requirement = "required";
            avoid_same_authenticator_register = true;
          };
        };
        private-u = {
          display_name = "Private (Local SSO)";

          # SMTP settings
          smtp_server ={
            host = config.my.mail.smtp.host;
            from = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
            auth = {
              username = config.my.mail.smtp.username;
              passwordFile = config.sops.secrets."mail/smtp/password".path;
            };
          };
        };
        public-m = {
          display_name = "Public";

          # SMTP settings
          smtp_server ={
            host = config.my.mail.smtp.host;
            from = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
            auth = {
              username = config.my.mail.smtp.username;
              passwordFile = config.sops.secrets."mail/smtp/password".path;
            };
          };
        };
        nak-m = {
          display_name = "NAK";

          # SMTP settings
          smtp_server ={
            host = config.my.mail.smtp.host;
            from = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
            auth = {
              username = config.my.mail.smtp.username;
              passwordFile = config.sops.secrets."mail/smtp/password".path;
            };
          };
        };
      };
    };
  };
}