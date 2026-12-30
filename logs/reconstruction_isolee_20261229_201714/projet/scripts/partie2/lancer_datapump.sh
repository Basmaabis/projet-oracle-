#!/bin/sh
set -eu
export ORACLE_PDB_SID=FREEPDB1
case "${1:-}" in
  export) exec expdp '"/ as sysdba"' parfile=/scripts/scripts/partie2/export.par "flashback_scn=${2:?SCN requis}" ;;
  import) exec impdp '"/ as sysdba"' parfile=/scripts/scripts/partie2/import.par ;;
  *) echo "Usage : sh lancer_datapump.sh export SCN | import" >&2; exit 2 ;;
esac
