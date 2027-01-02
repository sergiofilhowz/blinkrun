#!/bin/bash
# service.sh start|pause|stop|restart|status: what brings questions and answers, as a unit of its own. Stopping it gives up the place in the queue; a pause lets the round that runs end first.
Q=/home/sergio/.local/share/iii/claude-accounts/account-5/jobs/cda5d477/tmp/perguntas
case "$1" in
  start) rm -f "$Q/.pause"; systemd-run --user --collect -d --unit=blinkrun-ask -p WorkingDirectory="$Q" --setenv=PATH="$PATH" --setenv=HOME="$HOME" /usr/bin/python3 "$Q/.tools/serve.py" ;;
  pause) touch "$Q/.pause" ;;
  stop) systemctl --user stop blinkrun-ask ;;
  restart) systemctl --user stop blinkrun-ask; sleep 1; "$0" start ;;
  status) systemctl --user status blinkrun-ask --no-pager | head -20; tail -5 "$Q/rounds.log" | cut -c1-300 ;;
  *) sed -n 2p "$0"; exit 1 ;;
esac
