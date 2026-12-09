#!/bin/bash
set -euo pipefail

# Starts this container's Rex server and joins it to the tailnet with Rex's
# built-in Tailscale. Runs on every container start (postStartCommand).
# No-op unless DEVC_REX is set.

[[ -n "${DEVC_REX:-}" ]] || exit 0

if [[ "$(id -u)" -eq 0 ]]; then
  echo "rex-start: refusing to run as root (Rex disables program resume for root servers)" >&2
  exit 1
fi

# Tailscale device names allow only lowercase letters, digits and hyphens.
hostname=$(printf '%s' "${DEVC_REX_HOSTNAME:-}" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '-' | sed -e 's/--*/-/g' -e 's/^-//' -e 's/-$//')
if [[ -z "$hostname" ]]; then
  echo "rex-start: DEVC_REX_HOSTNAME '${DEVC_REX_HOSTNAME:-}' has no usable characters" >&2
  exit 1
fi

# Succeeds and changes nothing when the server is already running.
rex server start --tailscale --tailscale-hostname "$hostname"
