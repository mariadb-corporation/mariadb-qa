#!/bin/bash
# Set up an N-node MariaDB RAFT or Galera cluster from internal development branch builds
# (see raft_cluster_setup_steps.txt).
# Run from any host with passwordless ssh + sudo access to all nodes.
#
# This is the development-branch sibling of raft_cluster_setup.sh, which selects the server by version (--version) and
# keeps the mariadb-raft plugin on CRAFT main/latest. Here a build is named by branch and commit, for the server (ES)
# and for the mariadb-raft plugin (CRAFT), through the options below. The two scripts are complete and independent on
# purpose: nothing is shared or sourced. What is meant to differ is the build selection; the rest (config templates,
# install steps, apt handling) is duplicated, so a change to it has to be made in both files.
# `diff raft_cluster_setup.sh raft_cluster_setup_dev_branch.sh` lists the intended differences.
#
# Usage: ./raft_cluster_setup_dev_branch.sh [--raft|--galera] [--dry-run] [--es-branch B] [--es-build SHA] \
#          [--craft-branch B] [--craft-build SHA] [-s key=value]... [node ...]
# Any number of nodes; default: temp-4 temp-5 temp-6. The first node bootstraps
# the cluster; raft_node_id (raft) / wsrep_node_name (galera) is node1..nodeN by position.
#
# Before anything is changed (also with --dry-run, which only reads), every node is checked, as root, for the apt
# credentials of the ES repo: the file APT_AUTH (set below, netrc format, as apt reads it) must exist and have an
# entry for es-repo.mariadb.net, and es-repo must answer HTTP 200 with it for the package indexes of the builds asked
# for (the CRAFT one too, in raft mode). Each failing node is reported with its own message, all at once, and any
# failure stops the script before a node is purged. The first node then looks the builds up (read-only): the server
# build must have a mariadb-server package and, in raft mode, the CRAFT build a mariadb-raft package.
#
# Builds. Each names a directory under https://es-repo.mariadb.net/jenkins/ and is given by an option (--es-build SHA or
# --es-build=SHA), on the command line only: the environment is not read. An exported ES_BRANCH, ES_BUILD, CRAFT_BRANCH
# or CRAFT_BUILD stops the script (exit 2), so that a stale export in a shell, or a driver that still passes the builds
# that way, cannot leave a run on the defaults unnoticed. With none given this installs the latest build of
# DEFAULT_ES_BRANCH and of CRAFT main, as raft_cluster_setup.sh does without --version. A branch that is not one plain
# directory name, or a build that is neither 40 hex digits nor "latest", stops the script before anything else happens
# (exit 2). The script logs each pin first, and whether it was given or is the default, also with --dry-run. The CRAFT
# options are not used with --galera: giving one there is an error (exit 2).
# The builds are looked up and must exist before anything is purged. For a commit id the exact mariadb-server (and, with
# --galera, galera-enterprise-4 and mariadb-backup) versions found are installed, so the build asked for cannot be
# swapped for another one; not for "latest" (it moves, apt takes what it holds then). Every es-repo line in
# /etc/apt/sources.list on the nodes is replaced so that only these builds are visible, and
# /etc/apt/preferences.d/zz-es-repo.pref is written (es-repo priority 1001): a node that pins another repo higher, as
# dlm.mariadb.com at 1000 on the susil nodes, would otherwise fail with "held broken packages". apt retries a failed
# download up to 5 times.
#
# Options:
#   --raft                Set up a RAFT cluster (default)
#   --galera              Set up a Galera cluster (galera-enterprise-4, mariabackup SST)
#   --dry-run             Check the apt credentials and the package indexes, look both builds up and print what
#                         would be installed, then stop. Nothing on the nodes is changed.
#   --es-branch B         Server branch: a directory under ENTERPRISE/ (default DEFAULT_ES_BRANCH, below)
#   --es-build SHA        Server build: a 40-character commit id, or latest (default latest)
#   --craft-branch B      mariadb-raft plugin branch: a directory under CRAFT/, main or a PR branch (default main).
#                         Raft mode only.
#   --craft-build SHA     mariadb-raft plugin build: a 40-character commit id, or latest (default latest).
#                         Raft mode only.
#   -s, --set key=value   Override a config setting (repeatable). Replaces the
#                         default line(s) for that key, or adds it if not in the
#                         default config. Repeat the same key to emit it several
#                         times (e.g. plugin_load_add). Applied to all nodes.
#                         raft_node_id cannot be set in raft mode (it is per node).
#   -h, --help            Show this help
#
# Example:
#   ./raft_cluster_setup_dev_branch.sh --dry-run   # latest of DEFAULT_ES_BRANCH and of CRAFT main: look only
#   ./raft_cluster_setup_dev_branch.sh --es-build <40-hex> temp-4 temp-5 temp-6
#   ./raft_cluster_setup_dev_branch.sh --es-branch <branch> --es-build <40-hex> \
#     --craft-branch <pr-branch> --craft-build <40-hex> -s raft_log_level=DEBUG -s wsrep_cluster_name='"qa"' a b c d e
#
# Note: the config references /etc/mysql/encryption/keyfile (file_key_management).
# This script does not create it; it must exist on every node before mariadb starts.

set -euo pipefail

MODE=raft
OVERRIDES=""
DRY_RUN=0
POSITIONAL=()
# The builds come from the options only; the environment is not read. A variable of these names that is set (a stale
# export, or a driver that still passes the builds that way) is noted here and reported once the options are parsed, so
# that --help still works. It stops the script: ignored, it would leave the run on the defaults ("latest").
STALE_ENV=""
for pin in ES_BRANCH ES_BUILD CRAFT_BRANCH CRAFT_BUILD; do
  [ -z "${!pin:-}" ] || STALE_ENV+=" $pin"
done
ES_BRANCH=""; ES_BUILD=""; CRAFT_BRANCH=""; CRAFT_BUILD=""   # empty = not given; set by cli_pin, else by default_pin below
# The option of a pin: ES_BUILD -> --es-build
opt_name() { local o=${1,,}; echo "--${o//_/-}"; }
# --es-branch, --es-build, --craft-branch, --craft-build: $1 = the option, $2 = its value. A missing value, or another
# option where the value belongs, is an error.
cli_pin() {
  local var=${1#--}; var=${var^^}; var=${var//-/_}
  case $2 in ''|-*) echo "ERROR: $1 needs a value" >&2; exit 2 ;; esac
  printf -v "$var" %s "$2"
}
while [ $# -gt 0 ]; do
  case $1 in
    -s|--set)
      [ $# -ge 2 ] || { echo "ERROR: $1 needs key=value" >&2; exit 2; }
      kv=$2; shift 2 ;;
    --set=*) kv=${1#--set=}; shift ;;
    --raft) MODE=raft; shift; continue ;;
    --galera) MODE=galera; shift; continue ;;
    --es-branch|--es-build|--craft-branch|--craft-build)
      cli_pin "$1" "${2:-}"; shift 2; continue ;;
    --es-branch=*|--es-build=*|--craft-branch=*|--craft-build=*)
      cli_pin "${1%%=*}" "${1#*=}"; shift; continue ;;
    --version|--version=*)
      echo "ERROR: $1 belongs to raft_cluster_setup.sh (versions). Here the builds are named by --es-branch, --es-build, --craft-branch and --craft-build (see --help)." >&2
      exit 2 ;;
    --dry-run) DRY_RUN=1; shift; continue ;;
    -h|--help) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "ERROR: unknown option $1" >&2; exit 2 ;;
    *) POSITIONAL+=("$1"); shift; continue ;;
  esac
  case $kv in
    [A-Za-z_]*=*) ;;
    *) echo "ERROR: invalid setting '$kv' (expected key=value)" >&2; exit 2 ;;
  esac
  OVERRIDES+="$kv"$'\n'
done

if [ -n "$STALE_ENV" ]; then
  for pin in $STALE_ENV; do
    echo "ERROR: $pin is set in the environment; this script does not read it. Use $(opt_name "$pin") (or unset $pin)." >&2
  done
  exit 2
fi

if [ "$MODE" = raft ] && grep -q '^raft_node_id=' <<<"$OVERRIDES"; then
  echo "ERROR: raft_node_id is per node and cannot be overridden" >&2; exit 2
fi

case ${#POSITIONAL[@]} in
  0) NODES=(temp-4 temp-5 temp-6) ;;
  *) NODES=("${POSITIONAL[@]}") ;;
esac
if [ $(( ${#NODES[@]} % 2 )) -eq 0 ]; then
  echo "WARNING: ${#NODES[@]} nodes (even); an odd number is recommended for quorum" >&2
fi

SSH_OPTS="-o StrictHostKeyChecking=no -o BatchMode=yes"
CONF_DIR=/etc/mysql/mariadb.conf.d
CONF=mariadb-$MODE.cnf
STALE_CONFS=""
for m in raft galera; do
  [ "$m" = "$MODE" ] || STALE_CONFS+="mariadb-$m.cnf mariadb-$m.cnf.bk "
done
# The builds (see the header). DEFAULT_ES_BRANCH: the branch under https://es-repo.mariadb.net/jenkins/ENTERPRISE/ that
# --es-branch defaults to. Point it at the new major (13.x, ...) when that becomes the one to test.
DEFAULT_ES_BRANCH=12.3-enterprise
ES_BASE=https://es-repo.mariadb.net/jenkins/ENTERPRISE
# The apt credentials for es-repo, on every node: preflight_apt_auth checks them first, and they are read as root.
APT_AUTH=/etc/apt/auth.conf.d/apt_auth.conf
# The repo of the mariadb-raft plugin (raft mode): CRAFT/<CRAFT_BRANCH>/<CRAFT_BUILD>/. --craft-branch defaults to main.
CRAFT_BASE=https://es-repo.mariadb.net/jenkins/CRAFT
DEFAULT_CRAFT_BRANCH=main
# Each pin is the option when it was given, else the default. $1 = the pin (ES_BRANCH, ...), $2 = its default. Sets
# ${1}_SRC to "given" or "default", for the log.
default_pin() {
  if [ -n "${!1}" ]; then printf -v "${1}_SRC" %s given
  else printf -v "$1" %s "$2"; printf -v "${1}_SRC" %s default
  fi
}
default_pin ES_BRANCH "$DEFAULT_ES_BRANCH"
default_pin ES_BUILD latest
default_pin CRAFT_BRANCH "$DEFAULT_CRAFT_BRANCH"
default_pin CRAFT_BUILD latest
ES_BUILD=${ES_BUILD,,}; CRAFT_BUILD=${CRAFT_BUILD,,}
# A branch is one directory name; a build is a 40-character commit id or "latest". The values go into URLs and into
# commands run on the nodes, so nothing else is accepted.
for pin in ES_BRANCH CRAFT_BRANCH; do
  [[ ${!pin} =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] ||
    { echo "ERROR: invalid $(opt_name "$pin") '${!pin}' (expected one directory name, such as 12.3-enterprise or main)" >&2; exit 2; }
done
for pin in ES_BUILD CRAFT_BUILD; do
  [ "${!pin}" = latest ] || [[ ${!pin} =~ ^[0-9a-f]{40}$ ]] ||
    { echo "ERROR: invalid $(opt_name "$pin") '${!pin}' (expected a 40-character commit id, or latest)" >&2; exit 2; }
done
# The CRAFT options only matter in raft mode (the mariadb-raft plugin); with --galera the CRAFT line stays main/latest,
# so giving one there is a contradiction: an error, before anything is done.
if [ "$MODE" = galera ] && { [ "$CRAFT_BRANCH_SRC" = given ] || [ "$CRAFT_BUILD_SRC" = given ]; }; then
  echo "ERROR: --craft-branch and --craft-build are not used with --galera (there is no mariadb-raft plugin)" >&2; exit 2
fi
# Set by the lookups (resolve_build, resolve_craft).
ES_SERVER_VER=""; ES_GALERA_VER=""; ES_BACKUP_VER=""; CRAFT_RAFT_VER=""
set_repo_lines() {
  REPO_LINES="deb [trusted=yes] $ES_BASE/$ES_BRANCH/$ES_BUILD/DEB/ ubuntu-2404/
deb [trusted=yes] $CRAFT_BASE/$CRAFT_BRANCH/$CRAFT_BUILD/DEB/ ubuntu-2404/"
}

CLUSTER_ADDRESS=$(IFS=,; echo "${NODES[*]}")
APT_INSTALL_FLAGS="--allow-downgrades"   # galera-enterprise-4 survives the purge: an older build means a downgrade, which apt -y refuses
case $MODE in
  raft) PACKAGES="mariadb-server mariadb-raft" ;;
  galera) PACKAGES="mariadb-server galera-enterprise-4 mariadb-backup" ;;
esac

run() { local node=$1; shift; ssh $SSH_OPTS "$node" "$@"; }
log() { echo "=== $(date +%T) $*"; }

# --- apt credentials check ---

# Runs as root on one node (apt reads the credentials as root, whatever the file mode). Args: auth-file url...
# Prints MISSING, EMPTY or NOCURL, and stops, when the file or curl is not there; else one line per url:
#   OK <url>            es-repo accepted the credentials (HTTP 200)
#   NOENTRY <url>       the file has no entry for the host of <url>
#   HTTP <code> <url>   any other answer (000: none)
# It only reads and fetches. Nothing from the credential file is printed.
apt_auth_check_script() {
  cat <<'REMOTE'
auth=$1; shift
[ -e "$auth" ] || { echo MISSING; exit 0; }
[ -s "$auth" ] || { echo EMPTY; exit 0; }
command -v curl >/dev/null || { echo NOCURL; exit 0; }
for url in "$@"; do
  host=${url#*://}; host=${host%%/*}; host=${host%%:*}
  if ! grep -qF "$host" "$auth"; then echo "NOENTRY $url"; continue; fi
  code=$(curl -s -o /dev/null -m 30 --netrc-file "$auth" -w '%{http_code}' "$url") || true
  if [ "$code" = 200 ]; then echo "OK $url"; else echo "HTTP ${code:-000} $url"; fi
done
REMOTE
}

# Every node needs working apt credentials for es-repo, or its install fails after the purge. Checks all nodes, reports
# each problem with its own message, and stops if there is one. The package indexes checked are the ones the install
# reads: the ES build and, in raft mode, the CRAFT build asked for, so a branch or commit that does not exist (HTTP 404)
# stops the script here, on every node, before anything is purged.
preflight_apt_auth() {
  local node out st rest args url host code bad=0 urls=()
  urls=("$ES_BASE/$ES_BRANCH/$ES_BUILD/DEB/ubuntu-2404/Packages.gz")
  if [ "$MODE" = raft ]; then urls+=("$CRAFT_BASE/$CRAFT_BRANCH/$CRAFT_BUILD/DEB/ubuntu-2404/Packages.gz"); fi
  args="'$APT_AUTH'"
  for url in "${urls[@]}"; do args+=" '$url'"; done
  log "checking the apt credentials ($APT_AUTH) on ${NODES[*]}"
  for node in "${NODES[@]}"; do
    if ! out=$(apt_auth_check_script | run "$node" "sudo -n bash -s -- $args"); then
      echo "ERROR: [$node] cannot check the apt credentials (ssh, or passwordless sudo, failed)" >&2
      bad=1; continue
    fi
    if [ -z "$out" ]; then echo "ERROR: [$node] the apt credentials check gave no answer" >&2; bad=1; continue; fi
    while read -r st rest; do
      case $st in
        OK) ;;
        MISSING) echo "ERROR: [$node] $APT_AUTH does not exist (es-repo answers 401 without credentials)" >&2; bad=1 ;;
        EMPTY) echo "ERROR: [$node] $APT_AUTH is empty" >&2; bad=1 ;;
        NOCURL) echo "ERROR: [$node] curl is not installed (needed to check the credentials)" >&2; bad=1 ;;
        NOENTRY)
          host=${rest#*://}; host=${host%%/*}; host=${host%%:*}
          echo "ERROR: [$node] $APT_AUTH has no entry for $host" >&2; bad=1 ;;
        HTTP)
          code=${rest%% *}; url=${rest#* }
          case $code in
            401|403) echo "ERROR: [$node] es-repo rejected the credentials in $APT_AUTH (HTTP $code for $url)" >&2 ;;
            404) echo "ERROR: [$node] es-repo has no $url (HTTP 404): that branch or build does not exist" >&2 ;;
            000) echo "ERROR: [$node] no answer from es-repo.mariadb.net for $url (network, DNS or TLS)" >&2 ;;
            *) echo "ERROR: [$node] unexpected HTTP $code from $url" >&2 ;;
          esac
          bad=1 ;;
        *) echo "ERROR: [$node] unexpected answer from the credentials check: $st $rest" >&2; bad=1 ;;
      esac
    done <<<"$out"
  done
  if [ "$bad" != 0 ]; then
    echo "ERROR: the apt credentials are not usable on every node; nothing was changed" >&2; exit 1
  fi
  log "apt credentials OK on every node (es-repo answered HTTP 200 for the package index)"
}

# --- Build lookups (ES, CRAFT) ---

# Runs on the first node, which has the apt credentials (read as root, like apt).
# Args: base auth branch build.
# Prints BUILD= SERVER= GALERA= BACKUP= lines, or one ERROR: line and exit 1. Read-only: it only fetches pages.
resolver_script() {
  cat <<'REMOTE'
base=$1 auth=$2 branch=$3 build=$4
get() { sudo -n curl -s --netrc-file "$auth" -m 60 "$1"; }   # as root: a credential file that only root can read works too
fail() { echo "ERROR: $*"; exit 1; }
# "<mariadb-server> <galera-enterprise-4> <mariadb-backup>" versions in the package index of build directory $1
versions() {
  get "$base/$branch/$1/DEB/ubuntu-2404/Packages.gz" | gunzip -c 2>/dev/null | awk '
    /^Package: / { pkg = $2; next }
    /^Version: / { if (!(pkg in v)) v[pkg] = $2 }
    END { if (v["mariadb-server"] != "")
            print v["mariadb-server"], (v["galera-enterprise-4"] == "" ? "-" : v["galera-enterprise-4"]), (v["mariadb-backup"] == "" ? "-" : v["mariadb-backup"]) }'
}
found() { set -- "$1" $2; echo "BUILD=$1"; echo "SERVER=$2"; echo "GALERA=$3"; echo "BACKUP=$4"; exit 0; }

# The build named by branch and commit id (or latest): that build as it is
v=$(versions "$build")
[ -n "$v" ] || fail "no package index at $branch/$build (no such build, or no answer from es-repo)"
found "$build" "$v"
REMOTE
}

# Look the ES build (ES_BRANCH/ES_BUILD, a commit id or "latest") up and set the exact package versions.
resolve_build() {
  local out k v
  log "looking up the ES build ($ES_BRANCH/$ES_BUILD) through ${NODES[0]} (read-only)"
  out=$(resolver_script | run "${NODES[0]}" "bash -s -- '$ES_BASE' '$APT_AUTH' '$ES_BRANCH' '$ES_BUILD'") || {
    printf '%s\n' "$out" >&2; echo "ERROR: the server build could not be resolved" >&2; exit 1; }
  ES_SERVER_VER=""; ES_GALERA_VER=""; ES_BACKUP_VER=""
  while IFS='=' read -r k v; do
    case $k in
      SERVER) ES_SERVER_VER=$v ;;
      GALERA) ES_GALERA_VER=$v ;;
      BACKUP) ES_BACKUP_VER=$v ;;
    esac
  done <<<"$out"
  if [ -z "$ES_SERVER_VER" ]; then
    printf '%s\n' "$out" >&2; echo "ERROR: unexpected answer while resolving the server build" >&2; exit 1
  fi
  if [ "$MODE" = galera ] && { [ "$ES_GALERA_VER" = - ] || [ "$ES_BACKUP_VER" = - ]; }; then
    echo "ERROR: build $ES_BRANCH/${ES_BUILD:0:8} has no galera-enterprise-4 and/or mariadb-backup package (needed for --galera)" >&2
    exit 1
  fi
  log "ES $ES_BRANCH/$ES_BUILD: mariadb-server $ES_SERVER_VER, galera-enterprise-4 $ES_GALERA_VER, mariadb-backup $ES_BACKUP_VER"
}

# Runs on the first node, like resolver_script. Args: base auth branch build.
# Prints RAFT=<mariadb-raft version>, or one ERROR: line and exit 1. Read-only: it only fetches the package index.
craft_resolver_script() {
  cat <<'REMOTE'
base=$1 auth=$2 branch=$3 build=$4
v=$(sudo -n curl -s --netrc-file "$auth" -m 60 "$base/$branch/$build/DEB/ubuntu-2404/Packages.gz" | gunzip -c 2>/dev/null |
  awk '/^Package: / { pkg = $2; next } /^Version: / { if (pkg == "mariadb-raft" && v == "") v = $2 } END { print v }')
[ -n "$v" ] || { echo "ERROR: no mariadb-raft package in the package index at $branch/$build (no such build, or no answer from es-repo)"; exit 1; }
echo "RAFT=$v"
REMOTE
}

# Look the CRAFT build (CRAFT_BRANCH/CRAFT_BUILD) up: it must have the mariadb-raft package the install needs.
resolve_craft() {
  local out k v
  log "looking up the CRAFT build ($CRAFT_BRANCH/$CRAFT_BUILD) through ${NODES[0]} (read-only)"
  out=$(craft_resolver_script | run "${NODES[0]}" "bash -s -- '$CRAFT_BASE' '$APT_AUTH' '$CRAFT_BRANCH' '$CRAFT_BUILD'") || {
    printf '%s\n' "$out" >&2; echo "ERROR: the CRAFT build could not be resolved" >&2; exit 1; }
  while IFS='=' read -r k v; do
    case $k in RAFT) CRAFT_RAFT_VER=$v ;; esac
  done <<<"$out"
  if [ -z "$CRAFT_RAFT_VER" ]; then
    printf '%s\n' "$out" >&2; echo "ERROR: unexpected answer while resolving the CRAFT build" >&2; exit 1
  fi
  log "CRAFT $CRAFT_BRANCH/$CRAFT_BUILD: mariadb-raft $CRAFT_RAFT_VER"
}

# For a commit id the exact versions are installed: a version missing from the repo then fails at once, by name, and
# the build asked for cannot be swapped for another one. Not for "latest": it moves, and the versions read a minute
# ago could be gone when apt runs, after the purge; apt takes what latest holds then. mariadb-raft is not pinned by
# version: the CRAFT line in sources.list, which shows only the build asked for, decides.
pin_packages() {
  [ "$ES_BUILD" != latest ] || return 0
  case $MODE in
    raft)   PACKAGES="'mariadb-server=$ES_SERVER_VER' mariadb-raft" ;;
    galera) PACKAGES="'mariadb-server=$ES_SERVER_VER' 'galera-enterprise-4=$ES_GALERA_VER' 'mariadb-backup=$ES_BACKUP_VER'" ;;
  esac
}

# The builds this run is about, and whether each was given or is the default: logged first.
print_pins() {
  log "ES    $ES_BASE/$ES_BRANCH/$ES_BUILD/   (--es-branch: $ES_BRANCH_SRC, --es-build: $ES_BUILD_SRC)"
  if [ "$MODE" = raft ]; then
    log "CRAFT $CRAFT_BASE/$CRAFT_BRANCH/$CRAFT_BUILD/   (--craft-branch: $CRAFT_BRANCH_SRC, --craft-build: $CRAFT_BUILD_SRC)"
  else
    log "CRAFT not used with --galera"
  fi
}

print_plan() {
  local line
  log "DRY RUN: $MODE cluster on ${NODES[*]}"
  log "every es-repo.mariadb.net/jenkins line in /etc/apt/sources.list is replaced by:"
  while IFS= read -r line; do echo "    $line"; done <<<"$REPO_LINES"
  log "and /etc/apt/preferences.d/zz-es-repo.pref is written: es-repo.mariadb.net priority 1001"
  log "apt install -y -o Acquire::Retries=5${APT_INSTALL_FLAGS:+ $APT_INSTALL_FLAGS} $PACKAGES"
  log "dry run: nothing was changed on the nodes"
}

# Step 1: binary package repos (identical on all nodes)
setup_repo() {
  local node=$1
  log "[$node] configuring apt repos (ES $ES_BRANCH/$ES_BUILD, CRAFT $CRAFT_BRANCH/$CRAFT_BUILD)"
  # Drop every earlier es-repo line first: a leftover 'latest' line would let apt pick a newer build than the one asked for
  run "$node" "
    sudo sed -i '\#es-repo\.mariadb\.net/jenkins/#d' /etc/apt/sources.list
    sudo tee -a /etc/apt/sources.list >/dev/null <<'EOF'
$REPO_LINES
EOF
  "
  # The builds asked for must outrank every other source. A node can pin another repo higher (dlm.mariadb.com at 1000 on
  # the susil nodes); apt then takes mariadb-common, mariadb-client-core, ... from there and the install fails with
  # "held broken packages", even with exact versions on mariadb-server and the others.
  printf '%s\n' \
    '# Written by raft_cluster_setup_dev_branch.sh: the es-repo builds outrank every other apt source.' \
    'Package: *' 'Pin: origin es-repo.mariadb.net' 'Pin-Priority: 1001' |
    run "$node" "sudo tee /etc/apt/preferences.d/zz-es-repo.pref >/dev/null"
}

# Default RAFT config; $1 = raft_node_id
raft_config() {
  local id=$1
  cat <<EOF
[mariadb]
# Standard MariaDB settings
default_storage_engine=InnoDB
innodb_autoinc_lock_mode=2
bind_address=0.0.0.0
general_log = 1
general_log_file = /tmp/general.log
log_error = /tmp/error.log

# MariaDB wsrep Configuration
# Binlog format must be ROW for wsrep
binlog_format=ROW
wsrep_provider=raft
wsrep_on=ON
wsrep_cluster_name="my_raft_cluster"

# MariaDB RAFT Configuration
plugin_maturity=gamma
plugin_load_add=raft
raft_tls_mode=DISABLED
raft_node_id=$id
raft_log_level=INFO
raft_flow_control_drift_limit=1000
raft_flow_control_max_throttle_rate=1000

# List of all nodes in the cluster (IP)
wsrep_cluster_address="$CLUSTER_ADDRESS"

# MGL-178
#plugin_load_add=file_key_management
#file_key_management_filename=/etc/mysql/encryption/keyfile
#log_bin=mysql-bin
#encrypt_binlog=ON
EOF
}

# Default Galera config; $1 = wsrep_node_name
galera_config() {
  local id=$1
  cat <<EOF
[mariadb]
# Standard MariaDB settings
default_storage_engine=InnoDB
innodb_autoinc_lock_mode=2
bind_address=0.0.0.0
general_log = 1
general_log_file = /tmp/general.log
log_error = /tmp/error.log

# MariaDB wsrep Configuration
# Binlog format must be ROW for wsrep
binlog_format=ROW
wsrep_on=ON
wsrep_provider=/usr/lib/galera/libgalera_enterprise_smm.so
wsrep_cluster_name="my_galera_cluster"
wsrep_node_name=$id
wsrep_sst_method=mariabackup

# List of all nodes in the cluster
wsrep_cluster_address="gcomm://$CLUSTER_ADDRESS"
EOF
}

base_config() { "${MODE}_config" "$@"; }

# Apply CLI overrides: replace all default lines for an overridden key with the
# override value(s) (at the position of the first one); append keys not present.
apply_overrides() {
  awk -v ov="$OVERRIDES" '
    BEGIN {
      n = split(ov, o, "\n")
      for (i = 1; i <= n; i++) {
        if (o[i] == "") continue
        k = o[i]; sub(/=.*/, "", k)
        if (!(k in vals)) order[++m] = k
        vals[k] = vals[k] o[i] "\n"
      }
    }
    /^[ \t]*[A-Za-z_][A-Za-z0-9_-]*[ \t]*=/ {
      k = $0; sub(/[ \t]*=.*/, "", k); sub(/^[ \t]+/, "", k)
      if (k in vals) {
        if (!(k in done)) { printf "%s", vals[k]; done[k] = 1 }
        next
      }
    }
    { print }
    END {
      first = 1
      for (i = 1; i <= m; i++) {
        if (order[i] in done) continue
        if (first) { print "\n# CLI overrides"; first = 0 }
        printf "%s", vals[order[i]]
      }
    }'
}

# Step 2: config file (identical except the node id/name)
write_config() {
  local node=$1 id=$2
  log "[$node] writing $CONF ($MODE, node id $id)"
  base_config "$id" | apply_overrides |
    run "$node" "sudo mkdir -p $CONF_DIR && sudo tee $CONF_DIR/$CONF >/dev/null"
}

# Step 3 @ AllNodes: purge old packages, wipe datadir, install fresh, keep config aside as .bk
install_node() {
  local node=$1
  log "[$node] purge + install"
  run "$node" "
    set -x
    sudo systemctl stop mariadb || true
    sleep 5
    # 'mysql*' also removes mariadb-server (mysql-common comes from the ES repo), whose postrm asks 'Remove all MariaDB
    # databases?': answer it in advance. Matters when a build is switched on nodes that already run a server.
    echo 'mariadb-server mariadb-server/postrm_remove_databases boolean true' | sudo debconf-set-selections
    sudo apt -y purge 'mysql*'
    sleep 5
    echo 'mariadb-server mariadb-server/postrm_remove_databases boolean true' | sudo debconf-set-selections
    sudo apt -y purge 'mariadb*'
    sleep 5
    sudo apt -y autoremove
    sleep 5
    # Wipe stale datadir/raft state (grastate.dat etc.) left by earlier clusters
    sudo find /var/lib/mysql -mindepth 1 -delete 2>/dev/null || true
    sudo rm -f /tmp/error.log /tmp/general.log
    # -o Acquire::Retries=5: a download that fails once (a short archive outage) is retried instead of aborting the
    # install after the purge
    sudo apt update -y -o Acquire::Retries=5
    sleep 5
    cd $CONF_DIR
    # Remove the other mode's config left by an earlier cluster (it would load the wrong provider)
    sudo rm -f $STALE_CONFS
    [ -f $CONF ] && sudo mv $CONF $CONF.bk
    sudo apt install -y -o Acquire::Retries=5${APT_INSTALL_FLAGS:+ $APT_INSTALL_FLAGS} $PACKAGES
    sleep 5
    sudo systemctl status mariadb --no-pager || true
  "
}

# After the install step: the server must be installed, and at the version asked for. The install snippet above has no
# error handling, so without this a failed install on the first node would go on to purge the other nodes too.
verify_install() {
  local node=$1 got
  got=$(run "$node" "dpkg-query -W -f='\${db:Status-Abbrev} \${Version}\n' mariadb-server 2>/dev/null" | awk '$1 == "ii" { print $2 }') || true
  if [ -z "$got" ]; then
    echo "ERROR: [$node] mariadb-server is not installed after the install step; stopping before the other nodes are changed" >&2
    exit 1
  fi
  if [ "$ES_BUILD" != latest ] && [ "$got" != "$ES_SERVER_VER" ]; then
    echo "ERROR: [$node] mariadb-server $got is installed, not the requested $ES_SERVER_VER; stopping before the other nodes are changed" >&2
    exit 1
  fi
  log "[$node] mariadb-server $got installed"
}

restore_config() {
  local node=$1
  run "$node" "
    sudo systemctl stop mariadb || true
    sleep 5
    cd $CONF_DIR
    sudo mv $CONF.bk $CONF
  "
}

# --- main ---
# The pins first: the builds this run is about are the first thing in the log, also with --dry-run.
print_pins
# The apt credentials and the package indexes of the builds asked for: a node without working credentials, or a build
# that does not exist, fails its install after it was purged.
preflight_apt_auth
# Then the builds: one without the packages needed stops the script before anything is purged.
resolve_build
if [ "$MODE" = raft ]; then resolve_craft; fi
pin_packages
set_repo_lines
if [ "$DRY_RUN" = 1 ]; then print_plan; exit 0; fi

for i in "${!NODES[@]}"; do
  n=${NODES[$i]}
  setup_repo "$n"
  write_config "$n" "node$((i + 1))"
  install_node "$n"
  verify_install "$n"
done

# Node1: bootstrap
log "[${NODES[0]}] bootstrapping $MODE cluster"
restore_config "${NODES[0]}"
run "${NODES[0]}" "sudo mariadb-new-cluster; sleep 5"

# Remaining nodes: join
for n in "${NODES[@]:1}"; do
  log "[$n] joining cluster"
  restore_config "$n"
  run "$n" "sudo systemctl start mariadb; sleep 5"
done

# Verify
log "[${NODES[0]}] checking cluster size (expect ${#NODES[@]})"
size=$(run "${NODES[0]}" "sudo mariadb -N -e \"show status like 'wsrep_cluster_size'\"" | awk '{print $2}')
echo "wsrep_cluster_size=$size"
if [ "$size" = "${#NODES[@]}" ]; then
  log "Cluster is up with ${#NODES[@]} nodes"
else
  log "ERROR: expected ${#NODES[@]} nodes, got '$size'"
  exit 1
fi

log "Check wsrep_provider_name"
provider=$(run "${NODES[0]}" "sudo mariadb -N -e \"show status like 'wsrep_provider_name'\"" | awk '{print $2}')
echo "wsrep_provider_name=$provider"

log "Check wsrep_cluster_address"
nodes=$(run "${NODES[0]}" "sudo mariadb -N -e \"show variables like 'wsrep_cluster_address'\"" | awk '{print $2}')
echo "wsrep_cluster_address=$nodes"

log "Create sysbench db and user"
run "${NODES[0]}" "sudo mariadb -N -e \"CREATE DATABASE IF NOT EXISTS sbtest;CREATE USER IF NOT EXISTS 'sbtest'@'%' IDENTIFIED BY 'Admin123$';GRANT ALL ON sbtest.* TO 'sbtest'@'%';\""
echo "$provider Cluster Setup is ready."
