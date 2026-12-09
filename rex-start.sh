#!/bin/bash
set -euo pipefail

# Starts this container's Rex server and joins it to the tailnet with Rex's
# built-in Tailscale. Runs on every container start (postStartCommand).
# No-op unless DEVC_REX=1.

case "${DEVC_REX:-}" in
"") exit 0 ;;
1) ;;
*)
	echo "rex-start: DEVC_REX must be 1 or unset (got: $DEVC_REX)" >&2
	exit 1
	;;
esac

if [[ "$(id -u)" -eq 0 ]]; then
	echo "rex-start: refusing to run as root (Rex disables program resume for root servers)" >&2
	exit 1
fi

# Tailscale device names are DNS labels: lowercase letters, digits and hyphens,
# at most 63 characters, no hyphen at either end.
hostname=$(
	printf '%s' "${DEVC_REX_HOSTNAME:-}" |
		tr '[:upper:]' '[:lower:]' |
		tr -c 'a-z0-9' '-' |
		sed -e 's/--*/-/g' -e 's/^-//' |
		cut -c 1-63 |
		sed -e 's/-$//'
)
if [[ -z "$hostname" ]]; then
	echo "rex-start: DEVC_REX_HOSTNAME '${DEVC_REX_HOSTNAME:-}' has no usable characters" >&2
	exit 1
fi

# Succeeds and changes nothing when the server is already running.
rex server start --tailscale --tailscale-hostname "$hostname"
