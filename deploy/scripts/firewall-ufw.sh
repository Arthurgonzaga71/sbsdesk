#!/usr/bin/env sh
set -eu
ufw default deny incoming
ufw allow 22/tcp # Restrinja depois a IPs administrativos/VPN.
ufw allow 80,443/tcp
ufw allow 21115:21117/tcp
ufw allow 21116/udp
ufw enable
