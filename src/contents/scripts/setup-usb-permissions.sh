#!/usr/bin/env bash
set -euo pipefail

if (( EUID == 0 )); then
    printf '%s\n' 'Run the widget tools as your regular desktop user.' >&2
    exit 1
fi

helper="$(dirname -- "${BASH_SOURCE[0]}")/read-ups.py"
rules_dir=/etc/udev/rules.d
target="$rules_dir/70-ups-buddies.rules"
marker='# Managed by UPS Buddies (com.ktapps.upsbuddies)'
rule_pattern='^SUBSYSTEM=="hidraw", IMPORT\{builtin\}="usb_id", ATTRS\{idVendor\}=="[0-9a-fA-F]{4}", ATTRS\{idProduct\}=="[0-9a-fA-F]{4}", ENV\{ID_USB_INTERFACE_NUM\}=="[0-9a-fA-F]{2}", TAG\+="uaccess"$'

generate_rule() {
    local rule
    if ! rule=$(python3 "$helper" --rule) || [[ ! $rule =~ $rule_pattern ]]; then
        printf '%s\n' 'No valid rule for a unique compatible UPS interface. Check the USB connection.' >&2
        return 1
    fi
    printf '%s\n%s\n' "$marker" "$rule"
}

root_controlled() {
    local owner mode
    [[ ! -L $1 ]] || return 1
    read -r owner mode < <(/usr/bin/stat -c '%u %a' -- "$1") || return 1
    [[ $owner == 0 && $mode =~ ^[0-7]{3,4}$ ]] && (( (8#$mode & 8#022) == 0 ))
}

managed_rule() {
    local contents
    [[ -f $target ]] && root_controlled "$target" || return 1
    contents=$(<"$target") || return 1
    [[ ${contents%%$'\n'*} == "$marker" && ${contents#*$'\n'} =~ $rule_pattern ]]
}

removable_rule() {
    local contents detected
    [[ -f $target ]] && root_controlled "$target" || return 1
    if managed_rule; then
        return 0
    fi
    # Older versions wrote only the generated rule. Verify it against the connected UPS.
    contents=$(<"$target") || return 1
    [[ $contents =~ $rule_pattern ]] || return 1
    detected=$(generate_rule) || return 1
    [[ $contents == "${detected#*$'\n'}" ]]
}

confirm() {
    local answer
    read -r -p 'Continue? [y/N] ' answer && [[ $answer == y || $answer == Y ]]
}

rule_exists() {
    [[ -e $target || -L $target ]]
}

action=${1:-check}
case "$action" in
    check|rule|add)
        for dependency in python3 upower; do
            if ! command -v "$dependency" >/dev/null; then
                printf 'Missing dependency: %s\n' "$dependency" >&2
                exit 127
            fi
        done
        ;;
    remove) ;;
    *) printf '%s\n' 'Usage: setup-usb-permissions.sh [check|rule|add|remove]' >&2; exit 2 ;;
esac

case "$action" in
    check) exec python3 "$helper" --check ;;
    rule) generate_rule; exit ;;
esac

if [[ ! -x /usr/bin/sudo || ! -x /usr/bin/udevadm ]]; then
    printf '%s\n' 'Guided changes require sudo and udevadm. See the manual instructions.' >&2
    exit 1
fi
if [[ ! -d $rules_dir ]] || ! root_controlled "$rules_dir"; then
    printf '%s\n' 'Expected a root-controlled udev rules directory. See the manual instructions.' >&2
    exit 1
fi

if [[ $action == add ]]; then
    proposed=$(generate_rule)
    printf 'Proposed rule for %s:\n%s\n' "$target" "$proposed"
    if rule_exists && { ! managed_rule || [[ $(<"$target") != "$proposed" ]]; }; then
        printf '%s\n' 'A different or unrecognised rule already exists. Review it manually.' >&2
        exit 1
    fi
else
    if ! rule_exists; then
        printf '%s\n' 'No UPS Buddies rule at the expected path. Other rules may still grant access.'
        exit 0
    fi
    if ! removable_rule; then
        printf '%s\n' 'This rule is not recognised as a UPS Buddies rule. Review it manually.' >&2
        exit 1
    fi
    proposed=$(<"$target")
    if [[ $proposed =~ $rule_pattern ]]; then
        printf '%s\n' 'This older unmarked rule matches the connected UPS.'
    fi
    printf 'Rule to remove from %s:\n%s\n' "$target" "$proposed"
fi

confirm || exit 0
/usr/bin/sudo -v
if [[ $action == add ]]; then
    if ! rule_exists; then
        # Stage a readable rule in the root-controlled directory, then publish it without replacing anything.
        staged=$(/usr/bin/sudo /usr/bin/mktemp -- "$rules_dir/.ups-buddies.XXXXXX")
        trap '/usr/bin/sudo /usr/bin/rm -f -- "$staged"' EXIT
        printf '%s\n' "$proposed" | /usr/bin/sudo /usr/bin/tee -- "$staged" >/dev/null
        /usr/bin/sudo /usr/bin/chmod 0644 -- "$staged"
        /usr/bin/sudo /usr/bin/ln -T -- "$staged" "$target"
        /usr/bin/sudo /usr/bin/rm -- "$staged"
        trap - EXIT
    fi
    if ! managed_rule || [[ $(<"$target") != "$proposed" ]]; then
        printf '%s\n' 'The expected rule was not installed. An existing rule may need manual review.' >&2
        exit 1
    fi
else
    if ! removable_rule || [[ $(<"$target") != "$proposed" ]]; then
        printf '%s\n' 'The rule changed during confirmation. Review it manually.' >&2
        exit 1
    fi
    /usr/bin/sudo /usr/bin/rm -- "$target"
fi

/usr/bin/sudo /usr/bin/udevadm control --reload-rules
printf '%s\n' 'Reconnect only the UPS USB data cable, then use Check USB permissions. Other rules may still grant access.'
