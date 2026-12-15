# Crowdsec Whitelist documentation
|Scenario|HTTP Verb|HTTP Status|Example target_uri|Regex|
|---|---|---|---|---|
|crowdsecurity/http-probing|GET|404|N/A|`^/_matrix/client/v3/rooms/[^/]+/state/[^/]+(/[^/]*)?(\\?.*)?$`
|''|''|''|N/A|`^/_matrix/client/v3/room_keys/keys/[^/]+/[^/]+?$`|
|''|''|''|N/A|`^/_matrix/client/v3/user/[^/]+/account_data/[^/]+?$`