#!/bin/bash
set -euo pipefail

# Tests for rex-start.sh. Runs it against a stub `rex` that records its arguments.
# Usage: ./rex-start.tests.sh

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/rex-start.sh"
STUB_DIR=$(mktemp -d "${TMPDIR:-/tmp}/rex-start-tests.XXXXXX")
ARGS_FILE="$STUB_DIR/args"
trap 'rm -r "$STUB_DIR"' EXIT

cat >"$STUB_DIR/rex" <<STUB
#!/bin/bash
printf '%s\n' "\$*" >"$ARGS_FILE"
STUB
chmod +x "$STUB_DIR/rex"

PASSED=0
FAILED=0

fail() {
	echo "FAIL: $1"
	FAILED=$((FAILED + 1))
}

# run DEVC_REX DEVC_REX_HOSTNAME -> sets RC and CALLED_WITH
run() {
	rm -f "$ARGS_FILE"
	RC=0
	DEVC_REX="$1" DEVC_REX_HOSTNAME="$2" PATH="$STUB_DIR:$PATH" "$SCRIPT" 2>/dev/null || RC=$?
	CALLED_WITH=""
	[[ -f "$ARGS_FILE" ]] && CALLED_WITH=$(cat "$ARGS_FILE")
	return 0
}

assert_hostname() {
	local input="$1" expected="$2"
	run 1 "$input"
	local want="server start --tailscale --tailscale-hostname $expected"
	if [[ "$RC" -eq 0 && "$CALLED_WITH" == "$want" ]]; then
		PASSED=$((PASSED + 1))
	else
		fail "hostname '$input': want '$want', got rc=$RC '$CALLED_WITH'"
	fi
}

# assert_not_started DEVC_REX DEVC_REX_HOSTNAME EXPECTED_RC
assert_not_started() {
	run "$1" "$2"
	if [[ "$RC" -eq "$3" && -z "$CALLED_WITH" ]]; then
		PASSED=$((PASSED + 1))
	else
		fail "DEVC_REX='$1' hostname='$2': want rc=$3 and no rex call, got rc=$RC '$CALLED_WITH'"
	fi
}

assert_hostname "devc-myproject" "devc-myproject"
assert_hostname "devc-.claude-devcontainer" "devc-claude-devcontainer"
assert_hostname "devc-My_Project" "devc-my-project"
assert_hostname "devc-my project" "devc-my-project"
assert_hostname "devc-trailing." "devc-trailing"
long_name="devc-$(printf 'a%.0s' {1..70})"
assert_hostname "$long_name" "devc-$(printf 'a%.0s' {1..58})"
# Cut lands on a hyphen: it must not end the name.
assert_hostname "$(printf 'a%.0s' {1..62})-bcd" "$(printf 'a%.0s' {1..62})"

assert_not_started "" "devc-myproject" 0
assert_not_started "0" "devc-myproject" 1
assert_not_started "true" "devc-myproject" 1
assert_not_started "1" "" 1
assert_not_started "1" "---" 1

echo "$PASSED passed, $FAILED failed"
[[ "$FAILED" -eq 0 ]]
