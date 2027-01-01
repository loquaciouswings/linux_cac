#!/usr/bin/env bash

# cac_state.sh
# Description: dump every piece of state cac_setup.sh owns, in a stable order,
#              so that two runs of the script can be diffed against each other

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=test/common.sh
. "$TEST_DIR/common.sh"


# dump the PKCS11 modules and certificates of a single NSS database directory
dump_nssdb ()
{
    local db_dir="$1"

    echo "== ${db_dir} modules"
    # numbered module names plus the library each resolves to; the rest of the
    # table is padding, uris and slot state that need not match between runs
    modutil -dbdir "sql:${db_dir}" -list 2>&1 \
        | grep -E '^[[:space:]]*([0-9]+\.|library name:)' \
        | sed 's/^[[:space:]]*//'

    echo "== ${db_dir} certs"
    certutil -d "sql:${db_dir}" -L 2>&1 | sort
} # dump_nssdb


main ()
{
    local db_dir

    echo "== pcscd.socket enabled: $(systemctl is-enabled pcscd.socket 2>&1)"

    while read -r db_dir
    do
        dump_nssdb "$db_dir"
    done < <(nss_dbs)

    # the script is expected to clean up after itself on every run
    echo "== artifacts"
    compgen -G "$ARTIFACT_GLOB" || echo "none"
} # main


main
