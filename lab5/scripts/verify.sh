#!/bin/sh
# Run in a test Linux guest with both modules initially unloaded.
set -eu

parameter=/sys/module/hello2/parameters/count

if [ "$(id -u)" -ne 0 ] || [ -d /sys/module/hello1 ] || [ -d /sys/module/hello2 ]; then
	printf '%s\n' 'Run as root with hello1 and hello2 unloaded.' >&2
	exit 1
fi

run() {
	printf '#'
	printf ' %s' "$@"
	printf '\n'
	"$@"
}

new_messages() {
	dmesg | tail -n "+$((start + 1))" | grep -E 'hello[12]:'
}

printf '\n%s\n' '=== hello2 without hello1 ==='
start=$(dmesg | wc -l)
if run insmod ./hello2.ko; then
	run rmmod hello2
	exit 1
else
	printf 'insmod exit status: %s\n' "$?"
fi
[ ! -d /sys/module/hello2 ]
log=$(new_messages)
printf '%s\n' "$log"
printf '%s\n' "$log" | grep -q 'Unknown symbol print_hello'

check_count() {
	expected=$1
	label=$2
	shift 2
	printf '\n=== %s ===\n' "$label"
	start=$(dmesg | wc -l)
	run insmod ./hello1.ko
	run insmod ./hello2.ko "$@"
	run cat "$parameter"
	[ "$(cat "$parameter")" = "$expected" ]
	run rmmod hello2
	run rmmod hello1
	log=$(new_messages)
	printf '# dmesg | tail -n +%s | grep hello\n' "$((start + 1))"
	printf '%s\n' "$log"
	[ "$(printf '%s\n' "$log" | grep -c 'hello1: Hello, world!' || :)" -eq "$expected" ]
	[ "$(printf '%s\n' "$log" | grep -c 'hello1: Print duration: [0-9]* ns' || :)" -eq "$expected" ]
	if [ "$expected" -eq 0 ] || [ "$expected" -ge 5 ]; then
		printf '%s\n' "$log" | grep -q "hello2: Unusual count=$expected"
	fi
}

check_count 1 'default parameter'
check_count 0 'count=0' count=0
check_count 3 'count=3' count=3
check_count 7 'count=7' count=7

printf '\n%s\n' '=== count=11 ==='
start=$(dmesg | wc -l)
run insmod ./hello1.ko
if run insmod ./hello2.ko count=11; then
	run rmmod hello2
	run rmmod hello1
	exit 1
else
	printf 'insmod exit status: %s\n' "$?"
fi
run test ! -d /sys/module/hello2
run rmmod hello1
log=$(new_messages)
printf '%s\n' "$log"
printf '%s\n' "$log" | grep -q 'hello2: Invalid count=11'
[ "$(printf '%s\n' "$log" | grep -c 'hello1: Hello, world!' || :)" -eq 0 ]
[ "$(printf '%s\n' "$log" | grep -c 'hello1: Print duration:' || :)" -eq 0 ]

printf '\n%s\n' 'All six checks passed.'
