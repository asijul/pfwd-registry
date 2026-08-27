#!/usr/bin/env bash

REGISTRY="${PFWD_REGISTRY:-${HOME}/.pfwd/registry.json}"
DEFAULT_PROTO="tcp"

registry_init() {
  local dir
  dir="$(dirname "$REGISTRY")"
  mkdir -p "$dir"
  if [[ ! -f "$REGISTRY" ]]; then
    cat >"$REGISTRY" <<'EOF'
{
  "forwards": []
}
EOF
  fi
}

registry_lines() {
  [[ -f "$REGISTRY" ]] || return 0
  grep -E '^[[:space:]]*[{].*[}][,]*[[:space:]]*$' "$REGISTRY" || true
}

entry_name() {
  awk -F'"' '{print $4}' <<<"$1"
}

entry_local() {
  awk -F'"' '{print $8}' <<<"$1"
}

entry_remote_host() {
  awk -F'"' '{print $12}' <<<"$1"
}

entry_remote_port() {
  awk -F'"' '{print $16}' <<<"$1"
}

entry_proto() {
  awk -F'"' '{print $20}' <<<"$1"
}

registry_has_name() {
  local wanted="$1" line
  while IFS= read -r line; do
    [[ "$(entry_name "$line")" == "$wanted" ]] && return 0
  done < <(registry_lines)
  return 1
}

registry_conflict() {
  local port="$1" proto="$2" line
  while IFS= read -r line; do
    if [[ "$(entry_local "$line")" == "$port" && "$(entry_proto "$line")" == "$proto" ]]; then
      return 0
    fi
  done < <(registry_lines)
  return 1
}

registry_add_entry() {
  local entry="$1" line
  local -a entries=()
  registry_init
  while IFS= read -r line; do
    entries+=("$line")
  done < <(registry_lines)
  entries+=("$entry")
  {
    echo '{'
    echo '  "forwards": ['
    local i
    for i in "${!entries[@]}"; do
      if (( i + 1 < ${#entries[@]} )); then
        echo "    ${entries[$i]},"
      else
        echo "    ${entries[$i]}"
      fi
    done
    echo '  ]'
    echo '}'
  } >"$REGISTRY"
}

registry_remove_name() {
  local wanted="$1" line
  local -a entries=()
  registry_init
  while IFS= read -r line; do
    [[ "$(entry_name "$line")" == "$wanted" ]] && continue
    entries+=("$line")
  done < <(registry_lines)
  {
    echo '{'
    echo '  "forwards": ['
    local i
    for i in "${!entries[@]}"; do
      if (( i + 1 < ${#entries[@]} )); then
        echo "    ${entries[$i]},"
      else
        echo "    ${entries[$i]}"
      fi
    done
    echo '  ]'
    echo '}'
  } >"$REGISTRY"
}

config_value() {
  local key="$1" file="$2"
  awk -F': *' -v k="$key" '$1 == k { print $2; exit }' "$file"
}

load_config() {
  local cfg="${PFWD_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/pfwd/config.yml}"
  local val
  [[ -f "$cfg" ]] || return 0
  if [[ -z "${PFWD_REGISTRY:-}" ]]; then
    val="$(config_value registry "$cfg")"
    [[ -n "$val" ]] && REGISTRY="$val"
  fi
  val="$(config_value default_proto "$cfg")"
  [[ -n "$val" ]] && DEFAULT_PROTO="$val"
}
