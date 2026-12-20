path "secrets/data/creds/*" {
  capabilities = ["read"]
}

path "secrets/metadata/creds/*" {
  capabilities = ["read", "list"]
}