#!/bin/sh
# Run as root in a disposable Linux VM, from src after make.
# Use --bug only as the final command in a disposable guest.
set -eu

if [ "$(id -u)" -ne 0 ] || [ -d /sys/module/hello ]; then
	printf '%s\n' 'Run as root with hello unloaded.' >&2
	exit 1
fi

run() {
	printf '#'
	printf ' %s' "$@"
	printf '\n'
	"$@"
}

sections() {
	for section in .text .init.text .exit.text; do
		path=/sys/module/hello/sections/$section
		if [ -r "$path" ]; then
			run cat "$path"
		fi
	done
}

if [ "${1:-}" = '--bug' ]; then
	printf '\n%s\n' '=== BUG_ON with count=11 ==='
	start=$(dmesg | wc -l)
	if run insmod ./hello.ko count=11; then
		exit 1
	else
		printf 'insmod exit status: %s\n' "$?"
	fi
	printf '# dmesg | tail -n +%s\n' "$((start + 1))"
	dmesg | tail -n "+$((start + 1))"
	if [ -d /sys/module/hello ]; then
		sections
		if run timeout 8 rmmod hello; then
			printf '%s\n' 'Unexpected unload after the fault.' >&2
			exit 1
		else
			printf 'rmmod exit status: %s\n' "$?"
		fi
	fi
	exit 0
fi

printf '\n%s\n' '=== Normal run and module sections ==='
start=$(dmesg | wc -l)
run insmod ./hello.ko count=3
run cat /sys/module/hello/parameters/count
sections
run rmmod hello
log=$(dmesg | tail -n "+$((start + 1))" | grep 'hello:')
printf '%s\n' "$log"
[ "$(printf '%s\n' "$log" | grep -c 'Greeting time:')" -eq 3 ]

printf '\n%s\n' '=== Simulated allocation failure ==='
start=$(dmesg | wc -l)
if run insmod ./hello.ko count=7 fail_at=5; then
	run rmmod hello
	exit 1
else
	printf 'insmod exit status: %s\n' "$?"
fi
run test ! -d /sys/module/hello
log=$(dmesg | tail -n "+$((start + 1))" | grep 'hello:')
printf '%s\n' "$log"
[ "$(printf '%s\n' "$log" | grep -c 'Hello, world!')" -eq 4 ]
printf '%s\n' "$log" | grep -q 'Injecting allocation failure at greeting 5'

printf '\n%s\n' '=== Load after allocation failure ==='
start=$(dmesg | wc -l)
run insmod ./hello.ko
run rmmod hello
log=$(dmesg | tail -n "+$((start + 1))" | grep 'hello:')
printf '%s\n' "$log"
[ "$(printf '%s\n' "$log" | grep -c 'Greeting time:')" -eq 1 ]
