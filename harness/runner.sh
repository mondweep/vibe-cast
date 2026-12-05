#!/bin/bash
# Job runner: pulls gs://$B/jobs/<id>.sh, runs each once as user 'assess', pushes output to gs://$B/out/<id>.{log,rc}
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
id assess >/dev/null 2>&1 || { useradd -m -s /bin/bash assess; echo 'assess ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/assess; }
mkdir -p /var/lib/runner/{jobs,out,started}
GS="gcloud storage"
while true; do
  for j in $($GS ls "gs://$B/jobs/" 2>/dev/null | grep '\.sh$'); do
    n=$(basename "$j" .sh)
    [ -e /var/lib/runner/started/$n ] && continue
    touch /var/lib/runner/started/$n
    $GS cp "$j" /var/lib/runner/jobs/$n.sh -q 2>/dev/null; chmod 755 /var/lib/runner/jobs/$n.sh
    ( sudo -u assess -i bash /var/lib/runner/jobs/$n.sh > /var/lib/runner/out/$n.log 2>&1; echo $? > /var/lib/runner/out/$n.rc ) &
  done
  for f in /var/lib/runner/out/*.log /var/lib/runner/out/*.rc; do [ -e "$f" ] || continue
    if [ ! -e "$f.pushed" ] || [ "$f" -nt "$f.pushed" ]; then $GS cp "$f" "gs://$B/out/$(basename $f)" -q 2>/dev/null && touch "$f.pushed"; fi
  done
  sleep 10
done
