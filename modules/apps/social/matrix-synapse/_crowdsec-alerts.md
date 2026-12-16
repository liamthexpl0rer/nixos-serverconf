# Crowdsec Whitelist documentation
| Scenario | HTTP Verb | HTTP Status | target_uri | Regex |
|---|---|---|---|---|
| crowdsecurity/http-probing | GET | 404 | N/A | `^/_matrix/client/v3/rooms/[^/]+/state/[^/]+(/[^/]*)?(\\?.*)?$` |
| '' | '' | '' | N/A | `^/_matrix/client/v3/room_keys/keys/[^/]+/[^/]+?$` |
| '' | '' | '' | N/A | `^/_matrix/client/v3/user/[^/]+/account_data/[^/]+?$` |
| '' | '' | 400 | `/_matrix/client/v1/media/thumbnail/<server_name>/<something>?method=scale\u0026width=240\u0026height=240\u0026animated=false` | `^/_matrix/client/v1/media/thumbnail/[^/]+/[^/]+?$` |
| crowdsecurity/http-crawl-non_statics | GET | 200 | `/_matrix/client/v1/media/thumbnail/<server_name>/<something>?method=scale\u0026width=240\u0026height=240\u0026animated=false` | `^/_matrix/client/v1/media/thumbnail/[^/]+/[^/]+?$` |