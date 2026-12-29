# Share downloaded providers between checkouts. Terraform and OpenTofu fail when
# the directory is missing, rather than creating it.
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-${XDG_CACHE_HOME}/terraform/plugin-cache}"
[[ -d $TF_PLUGIN_CACHE_DIR ]] || mkdir -p "$TF_PLUGIN_CACHE_DIR"
