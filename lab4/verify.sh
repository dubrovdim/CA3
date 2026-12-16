#!/bin/sh
# Run as root in a test Linux VM with an unloaded hello module.
set -eu

module=${1:-./hello.ko}
parameter=/sys/module/hello/parameters/count

if [ "$(id -u)" -ne 0 ] || [ -d /sys/module/hello ]; then
	printf '%s\n' 'Run as root with hello unloaded.' >&2
	exit 1
fi

check_loaded() {
	expected=$1
	shift
	start=$(dmesg | wc -l)
	printf '\n# insmod %s' "$module"
	printf ' %s' "$@"
	printf '\n'
	insmod "$module" "$@"
	printf '# cat %s\n' "$parameter"
	actual=$(cat "$parameter")
	printf '%s\n# rmmod hello\n' "$actual"
	rmmod hello
	printf '# dmesg | tail -n +%s | grep hello:\n' "$((start + 1))"
	log=$(dmesg | tail -n "+$((start + 1))" | grep 'hello:')
	printf '%s\n' "$log"
	[ "$actual" = "$expected" ]
	[ "$(printf '%s\n' "$log" | grep -c 'Hello, world!' || :)" -eq "$expected" ]
	[ "$(printf '%s\n' "$log" | grep -c 'Greeting time: [0-9]* ns' || :)" -eq "$expected" ]
	if [ "$expected" -eq 0 ] || [ "$expected" -ge 5 ]; then
		printf '%s\n' "$log" | grep -q "Unusual count=$expected"
	fi
}

check_loaded 1
check_loaded 0 count=0
check_loaded 3 count=3
check_loaded 7 count=7

printf '\n# insmod %s count=11\n' "$module"
if insmod "$module" count=11; then
	rmmod hello
	printf '%s\n' 'Unexpected success for count=11.' >&2
	exit 1
fi
[ ! -d /sys/module/hello ]
printf '%s\n' '# test ! -d /sys/module/hello' 'hello is not loaded.'
dmesg | grep 'hello: Invalid count=11' | tail -n 1
printf '\n%s\n' 'All five checks passed.'
