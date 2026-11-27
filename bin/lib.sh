# Shared by bin/install and bin/vendor.

# plugin_parts DIR -> prints each part of DIR that makes an agent load it as a plugin
plugin_parts() {
  local part
  for part in .claude-plugin .codex-plugin hooks/hooks.json .mcp.json; do
    if [[ -e $1/$part ]]; then echo "$part"; fi
  done
}

# plugin_allowed REPO NAME -> 0 when REPO/plugins-allowed.txt lists NAME
plugin_allowed() {
  [[ -f $1/plugins-allowed.txt ]] && grep -v '^#' "$1/plugins-allowed.txt" | grep -qxF "$2"
}
