#!/bin/bash
# Set up an N-node MariaDB RAFT or Galera cluster (see raft_cluster_setup_steps.txt).
# Run from any host with passwordless ssh + sudo access to all nodes.
#
# Usage: ./raft_cluster_setup.sh [--raft|--galera] [--version VER] [--dry-run] [-s key=value]... [node ...]
# Any number of nodes; default: temp-4 temp-5 temp-6. The first node bootstraps
# the cluster; raft_node_id (raft) / wsrep_node_name (galera) is node1..nodeN by position.
#
# Before anything is changed (also with --dry-run, which only reads), every node is checked, as root, for the apt
# credentials of the ES repo: the file APT_AUTH (set below, netrc format, as apt reads it) must exist and have an
# entry for es-repo.mariadb.net, and es-repo must answer HTTP 200 with it for the package index the install reads
# (the CRAFT index too, in raft mode). Each failing node is reported with its own message, all at once, and any
# failure stops the script before a node is purged.
#
# Options:
#   --raft                Set up a RAFT cluster (default)
#   --galera              Set up a Galera cluster (galera-enterprise-4, mariabackup SST)
#   --version VER         Install a specific server build instead of the latest build of DEFAULT_ES_BRANCH
#                         (set below: the branch this script is meant to test; other versions stay reachable
#                         with this option). VER is one of:
#                           X.Y         latest build of branch X.Y-enterprise                 12.3   13.0
#                           X.Y.Z-N     release X.Y.Z-N: its own build if the repo has a      12.3.3-1
#                                       release directory for it, else the newest build
#                                       with server version X.Y.Z.N
#                           X.Y.Z       newest build with a server version X.Y.Z.*            12.3.3
#                           COMMIT      40-character commit id, on DEFAULT_ES_BRANCH
#                           X.Y/COMMIT  40-character commit id, on branch X.Y-enterprise
#                         Builds are the directories under https://es-repo.mariadb.net/jenkins/ENTERPRISE/<branch>/.
#                         The first node (it has the apt credentials) looks the build up read-only, and the build
#                         and its packages must exist before anything is purged. The exact package versions found
#                         are then installed (not for X.Y: latest moves, apt takes what it holds then), and every
#                         es-repo line in /etc/apt/sources.list on the nodes is replaced so that only that build
#                         is visible. /etc/apt/preferences.d/zz-es-repo.pref is written too (es-repo priority
#                         1001): a node that pins another repo higher, as dlm.mariadb.com at 1000 on the susil
#                         nodes, would otherwise fail with "held broken packages". In raft mode the mariadb-raft
#                         plugin (CRAFT repo) is not affected: it stays main/latest.
#   --dry-run             Check the apt credentials, look the build up and print what would be installed, then
#                         stop. Nothing on the nodes is changed.
#   -s, --set key=value   Override a config setting (repeatable). Replaces the
#                         default line(s) for that key, or adds it if not in the
#                         default config. Repeat the same key to emit it several
#                         times (e.g. plugin_load_add). Applied to all nodes.
#                         raft_node_id cannot be set in raft mode (it is per node).
#   -h, --help            Show this help
#
# Example:
#   ./raft_cluster_setup.sh -s raft_log_level=DEBUG -s wsrep_cluster_name='"qa"' a b c d e
#   ./raft_cluster_setup.sh --galera --version 12.3.3-1 --dry-run susil-1 susil-2 susil-3   # check first
#   ./raft_cluster_setup.sh --galera --version 12.3.3-1 susil-1 susil-2 susil-3
#
# Note: the config references /etc/mysql/encryption/keyfile (file_key_management).
# This script does not create it; it must exist on every node before mariadb starts.

set -euo pipefail

MODE=raft
OVERRIDES=""
VERSION=""
DRY_RUN=0
POSITIONAL=()
while [ $# -gt 0 ]; do
  case $1 in
    -s|--set)
      [ $# -ge 2 ] || { echo "ERROR: $1 needs key=value" >&2; exit 2; }
      kv=$2; shift 2 ;;
    --set=*) kv=${1#--set=}; shift ;;
    --raft) MODE=raft; shift; continue ;;
    --galera) MODE=galera; shift; continue ;;
    --version)
      [ $# -ge 2 ] && [ -n "$2" ] || { echo "ERROR: --version needs a value (X.Y, X.Y.Z, X.Y.Z-N or a commit id)" >&2; exit 2; }
      VERSION=$2; shift 2; continue ;;
    --version=*)
      VERSION=${1#--version=}
      [ -n "$VERSION" ] || { echo "ERROR: --version needs a value (X.Y, X.Y.Z, X.Y.Z-N or a commit id)" >&2; exit 2; }
      shift; continue ;;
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
# Server build. DEFAULT_ES_BRANCH: the branch under https://es-repo.mariadb.net/jenkins/ENTERPRISE/ whose latest
# build is installed when --version is not given. Point it at the new major (13.x, ...) when that becomes the one
# to test: older versions stay installable with --version.
DEFAULT_ES_BRANCH=12.3-enterprise
ES_BASE=https://es-repo.mariadb.net/jenkins/ENTERPRISE
# The apt credentials for es-repo, on every node: preflight_apt_auth checks them first, and they are read as root.
APT_AUTH=/etc/apt/auth.conf.d/apt_auth.conf
# The repo of the mariadb-raft plugin: main/latest, whatever the server version.
CRAFT_BASE=https://es-repo.mariadb.net/jenkins/CRAFT
# Set from the above, or by --version (resolve_build). ES_BUILD is a commit id, or "latest".
ES_BRANCH=$DEFAULT_ES_BRANCH
ES_BUILD=latest
ES_SERVER_VER=""; ES_GALERA_VER=""; ES_BACKUP_VER=""
set_repo_lines() {
  REPO_LINES="deb [trusted=yes] $ES_BASE/$ES_BRANCH/$ES_BUILD/DEB/ ubuntu-2404/
deb [trusted=yes] $CRAFT_BASE/main/latest/DEB/ ubuntu-2404/"
}

CLUSTER_ADDRESS=$(IFS=,; echo "${NODES[*]}")
APT_INSTALL_FLAGS=""   # --version sets --allow-downgrades (main)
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
# each problem with its own message, and stops if there is one. Runs before the build lookup, so ES_BRANCH and ES_BUILD
# are still the defaults here: the package index checked is the one a default run reads (the CRAFT one in raft mode too).
preflight_apt_auth() {
  local node out st rest args url host code bad=0 urls=()
  urls=("$ES_BASE/$ES_BRANCH/$ES_BUILD/DEB/ubuntu-2404/Packages.gz")
  if [ "$MODE" = raft ]; then urls+=("$CRAFT_BASE/main/latest/DEB/ubuntu-2404/Packages.gz"); fi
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

# --- Server build lookup (--version) ---

# Runs on the first node, which has the apt credentials (read as root, like apt).
# Args: base auth branch build label want exact.
# Prints BUILD= SERVER= GALERA= BACKUP= lines, or one ERROR: line and exit 1. Read-only: it only fetches pages.
resolver_script() {
  cat <<'REMOTE'
base=$1 auth=$2 branch=$3 build=$4 label=$5 want=$6 exact=$7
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

if [ -n "$build" ]; then            # branch latest, or a commit id: that build as it is
  v=$(versions "$build")
  [ -n "$v" ] || fail "no package index at $branch/$build (no such build, or no answer from es-repo)"
  found "$build" "$v"
fi

# A server version: X.Y.Z.N (exact=1) or X.Y.Z.*
wre=${want//./\\.}
if [ "$exact" = 1 ]; then vre="^([0-9]+:)?$wre\\+"; else vre="^([0-9]+:)?$wre[.+]"; fi
note=
if [ -n "$label" ]; then            # the release directory names the commit of the release build
  sha=$(get "$base/$label/" | grep -oE '[0-9a-f]{40}' | head -1)
  if [ -n "$sha" ]; then
    v=$(versions "$sha")
    if [ -n "$v" ] && [[ ${v%% *} =~ $vre ]]; then found "$sha" "$v"; fi
    note=" (release directory $label names build ${sha:0:8}, which has no matching packages under $branch)"
  fi
fi
# Otherwise the newest build (by the date in the directory listing) with that server version
list=$(get "$base/$branch/" | sed 's#</tr>#</tr>\n#g' |
  sed -nE 's#.*<a href="([0-9a-f]{40})/".*<td class="date">([0-9]{4})-([A-Za-z]{3})-([0-9]{2}) ([0-9]{2}):([0-9]{2})</td>.*#\2 \3 \4 \5\6 \1#p' |
  awk 'BEGIN { split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", m, " "); for (i = 1; i <= 12; i++) mon[m[i]] = sprintf("%02d", i) }
       { print $1 mon[$2] $3 $4, $5 }' | sort -r | awk '{ print $2 }')
[ -n "$list" ] || fail "cannot read the build list of $branch (no answer, no such branch, or the listing format changed)"
seen=
for b in $list; do
  v=$(versions "$b")
  [ -n "$v" ] || continue
  if [[ ${v%% *} =~ $vre ]]; then found "$b" "$v"; fi
  case " $seen " in *" ${v%% *} "*) ;; *) seen="$seen ${v%% *}" ;; esac
done
shown=$want; [ "$exact" = 1 ] || shown=$want.*
fail "no build with server version $shown in $branch$note; server versions there:$seen"
REMOTE
}

# Look a build up and set ES_BRANCH, ES_BUILD (a commit id, or "latest") and the exact package versions.
# $5 is 1 when $4 is a complete X.Y.Z.N server version.
resolve_build() {
  local branch=$1 build=$2 label=$3 want=$4 exact=$5 out k v
  log "looking up the ES build ($branch ${build:-${label:-$want}}) through ${NODES[0]} (read-only)"
  out=$(resolver_script | run "${NODES[0]}" "bash -s -- '$ES_BASE' '$APT_AUTH' '$branch' '$build' '$label' '$want' '$exact'") || {
    printf '%s\n' "$out" >&2; echo "ERROR: the server build could not be resolved" >&2; exit 1; }
  ES_BRANCH=$branch; ES_BUILD=""; ES_SERVER_VER=""; ES_GALERA_VER=""; ES_BACKUP_VER=""
  while IFS='=' read -r k v; do
    case $k in
      BUILD) ES_BUILD=$v ;;
      SERVER) ES_SERVER_VER=$v ;;
      GALERA) ES_GALERA_VER=$v ;;
      BACKUP) ES_BACKUP_VER=$v ;;
    esac
  done <<<"$out"
  if [ -z "$ES_BUILD" ] || [ -z "$ES_SERVER_VER" ]; then
    printf '%s\n' "$out" >&2; echo "ERROR: unexpected answer while resolving the server build" >&2; exit 1
  fi
  if [ "$MODE" = galera ] && { [ "$ES_GALERA_VER" = - ] || [ "$ES_BACKUP_VER" = - ]; }; then
    echo "ERROR: build $ES_BRANCH/${ES_BUILD:0:8} has no galera-enterprise-4 and/or mariadb-backup package (needed for --galera)" >&2
    exit 1
  fi
  log "ES $ES_BRANCH/$ES_BUILD: mariadb-server $ES_SERVER_VER, galera-enterprise-4 $ES_GALERA_VER, mariadb-backup $ES_BACKUP_VER"
}

# --version VER -> resolve_build arguments (see the header for the forms)
resolve_version() {
  local spec=${1,,}
  local re_branch='^([0-9]+\.[0-9]+)$'
  local re_commit='^(([0-9]+\.[0-9]+)/)?([0-9a-f]{40})$'
  local re_release='^([0-9]+\.[0-9]+)\.([0-9]+)([-.]([0-9]+))?$'
  if [[ $spec =~ $re_branch ]]; then
    resolve_build "${BASH_REMATCH[1]}-enterprise" latest "" "" 0
  elif [[ $spec =~ $re_commit ]]; then
    local cbranch=$DEFAULT_ES_BRANCH
    if [ -n "${BASH_REMATCH[2]:-}" ]; then cbranch=${BASH_REMATCH[2]}-enterprise; fi
    resolve_build "$cbranch" "${BASH_REMATCH[3]}" "" "" 0
  elif [[ $spec =~ $re_release ]]; then
    local xyz=${BASH_REMATCH[1]}.${BASH_REMATCH[2]} n=${BASH_REMATCH[4]:-} branch=${BASH_REMATCH[1]}-enterprise
    if [ -n "$n" ]; then resolve_build "$branch" "" "$xyz-$n" "$xyz.$n" 1; else resolve_build "$branch" "" "" "$xyz" 0; fi
  else
    echo "ERROR: invalid --version '$spec' (expected X.Y, X.Y.Z, X.Y.Z-N, or a 40-character commit id, optionally as X.Y/COMMIT)" >&2
    exit 2
  fi
}

# With --version the exact versions are installed: a version missing from the repo then fails at once, by name, and
# the build asked for cannot be swapped for another one. Not for "latest" (--version X.Y): it moves, and the versions
# read a minute ago could be gone when apt runs, after the purge; apt takes what latest holds then.
pin_packages() {
  [ "$ES_BUILD" != latest ] || return 0
  case $MODE in
    raft)   PACKAGES="'mariadb-server=$ES_SERVER_VER' mariadb-raft" ;;
    galera) PACKAGES="'mariadb-server=$ES_SERVER_VER' 'galera-enterprise-4=$ES_GALERA_VER' 'mariadb-backup=$ES_BACKUP_VER'" ;;
  esac
}

print_plan() {
  local line
  log "DRY RUN: $MODE cluster on ${NODES[*]}"
  if [ -n "$VERSION" ]; then log "--version $VERSION -> $ES_BRANCH/$ES_BUILD"
  else log "no --version: latest build of $ES_BRANCH (looked up for information only)"; fi
  log "mariadb-server $ES_SERVER_VER, galera-enterprise-4 $ES_GALERA_VER, mariadb-backup $ES_BACKUP_VER"
  log "every es-repo.mariadb.net/jenkins line in /etc/apt/sources.list is replaced by:"
  while IFS= read -r line; do echo "    $line"; done <<<"$REPO_LINES"
  if [ -n "$VERSION" ]; then log "and /etc/apt/preferences.d/zz-es-repo.pref is written: es-repo.mariadb.net priority 1001"; fi
  log "apt install -y${APT_INSTALL_FLAGS:+ $APT_INSTALL_FLAGS} $PACKAGES"
  log "dry run: nothing was changed on the nodes"
}

# Step 1: binary package repos (identical on all nodes)
setup_repo() {
  local node=$1
  log "[$node] configuring apt repos (ES $ES_BRANCH/$ES_BUILD)"
  # Drop every earlier es-repo line first: a leftover 'latest' line would let apt pick a newer build than the one asked for
  run "$node" "
    sudo sed -i '\#es-repo\.mariadb\.net/jenkins/#d' /etc/apt/sources.list
    sudo tee -a /etc/apt/sources.list >/dev/null <<'EOF'
$REPO_LINES
EOF
  "
  if [ -n "$VERSION" ]; then
    # The build asked for must outrank every other source. A node can pin another repo higher (dlm.mariadb.com at 1000 on
    # the susil nodes); apt then takes mariadb-common, mariadb-client-core, ... from there and the install fails with
    # "held broken packages", even with exact versions on mariadb-server and the others.
    printf '%s\n' \
      '# Written by raft_cluster_setup.sh --version: the es-repo build outranks every other apt source.' \
      'Package: *' 'Pin: origin es-repo.mariadb.net' 'Pin-Priority: 1001' |
      run "$node" "sudo tee /etc/apt/preferences.d/zz-es-repo.pref >/dev/null"
  fi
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
    # databases?': answer it in advance (same fix as raft_cluster_setup_pinned.sh). Matters when a version is switched on
    # nodes that already run a server.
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
    sudo apt update -y
    sleep 5
    cd $CONF_DIR
    # Remove the other mode's config left by an earlier cluster (it would load the wrong provider)
    sudo rm -f $STALE_CONFS
    [ -f $CONF ] && sudo mv $CONF $CONF.bk
    sudo apt install -y${APT_INSTALL_FLAGS:+ $APT_INSTALL_FLAGS} $PACKAGES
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
  if [ -n "$VERSION" ] && [ "$ES_BUILD" != latest ] && [ "$got" != "$ES_SERVER_VER" ]; then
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
# The apt credentials first: a node without working ones fails its install after it was purged.
preflight_apt_auth
# Then the server build: a build that does not exist stops the script before anything is purged.
if [ -n "$VERSION" ]; then
  resolve_version "$VERSION"
  pin_packages
  APT_INSTALL_FLAGS=--allow-downgrades   # galera-enterprise-4 survives the purge: an older build means a downgrade, which apt -y refuses
elif [ "$DRY_RUN" = 1 ]; then
  resolve_build "$DEFAULT_ES_BRANCH" latest "" "" 0   # for the plan only: a default run installs whatever apt picks
fi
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
