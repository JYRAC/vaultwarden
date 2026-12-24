# vault ブロック（接続先、証明書）は、entrypoint.sh が、経路に合わせて作って、この前に付ける。

auto_auth {
  method {
    type = "token_file"
    config = {
      token_file_path = "/tmp/vault-token"
    }
  }
}

# Litestream 用の S3 の鍵。GATE_ で始めると、ゲートが Vaultwarden には渡さない。
env_template "GATE_S3_ACCESS_KEY" {
  contents = "{{ with secret \"kv/data/secrets/shared/rclone-gdrive\" }}{{ .Data.data.access_key }}{{ end }}"
}

env_template "GATE_S3_SECRET_KEY" {
  contents = "{{ with secret \"kv/data/secrets/shared/rclone-gdrive\" }}{{ .Data.data.secret_key }}{{ end }}"
}

env_template "ADMIN_TOKEN" {
  contents = "{{ with secret \"kv/data/secrets/vaultwarden/config\" }}{{ .Data.data.admin_token }}{{ end }}"
}

env_template "SSO_CLIENT_SECRET" {
  contents = "{{ with secret \"kv/data/secrets/vaultwarden/config\" }}{{ .Data.data.sso_client_secret }}{{ end }}"
}

# ゲート専用の、読み取りだけのDB資格情報（Vaultwarden本体のロールとは別）。
# GATE_ で始まる環境変数は、ゲートが Vaultwarden の子プロセスには渡さない。
env_template "GATE_DB_USER" {
  contents = "{{ with secret \"database/creds/gate-reader\" }}{{ .Data.username }}.kuajmlczxracqobxkzee{{ end }}"
}

env_template "GATE_DB_PASSWORD" {
  contents = "{{ with secret \"database/creds/gate-reader\" }}{{ .Data.password }}{{ end }}"
}

# Vaultwarden本体は、ゲートが起動する（Dockerfile の GATE_CHILD_CMD）。
# ゲートは、`env -u` を通して起動する。Agent が OpenBao に出るための設定（SOCKS5 のプロキシ、
# OpenBao 向けの BAO_*）を、ゲートと Vaultwarden に渡さないため。渡すと、Vaultwarden の外向きの通信
# （Casdoor の SSO、Supabase など）まで、NetBird の SOCKS5 に流れて、失敗する。
exec {
  command = [
    "/usr/bin/env",
    "-u", "HTTPS_PROXY", "-u", "HTTP_PROXY", "-u", "NO_PROXY",
    "-u", "https_proxy", "-u", "http_proxy", "-u", "no_proxy",
    "-u", "BAO_ADDR", "-u", "BAO_CACERT", "-u", "BAO_TLS_SERVER_NAME", "-u", "BAO_CLIENT_TIMEOUT",
    "/start.sh"
  ]
  restart_on_secret_changes = "always"
}
