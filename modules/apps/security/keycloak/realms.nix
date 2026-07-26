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
          password_policy = "length(14) and upperCase(1) and lowerCase(1) and digits(1) and specialChars(1) and notUsername and passwordHistory(3)";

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
            user_verification_requirement = "preferred";
            avoid_same_authenticator_register = true;
          };
          web_authn_passwordless_policy = {
            relying_party_id = config.my.keycloak.domain;
            avoid_same_authenticator_register = true;
          };
        };
        private-u = {
          display_name = "Private (Local SSO)";
          password_policy = "length(14) and upperCase(1) and lowerCase(1) and digits(1) and specialChars(1) and notUsername and passwordHistory(3)";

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
            user_verification_requirement = "preferred";
            avoid_same_authenticator_register = true;
          };
          web_authn_passwordless_policy = {
            relying_party_id = config.my.keycloak.domain;
            avoid_same_authenticator_register = true;
          };
        };
        public-m = {
          display_name = "Public";
          password_policy = "length(14) and upperCase(1) and lowerCase(1) and digits(1) and specialChars(1) and notUsername and passwordHistory(3)";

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
            user_verification_requirement = "preferred";
            avoid_same_authenticator_register = true;
          };
          web_authn_passwordless_policy = {
            relying_party_id = config.my.keycloak.domain;
            avoid_same_authenticator_register = true;
          };
        };
        nak-m = {
          display_name = "NAK";
          password_policy = "length(14) and upperCase(1) and lowerCase(1) and digits(1) and specialChars(1) and notUsername and passwordHistory(3)";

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
            user_verification_requirement = "preferred";
            avoid_same_authenticator_register = true;
          };
          web_authn_passwordless_policy = {
            relying_party_id = config.my.keycloak.domain;
            avoid_same_authenticator_register = true;
          };
        };
      };
    };
  };
}