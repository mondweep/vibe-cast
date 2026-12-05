B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
ls -la ~/assess/evidence/agentic/ | grep review; pgrep -u assess -af claude | cut -c1-80
tail -3 ~/assess/evidence/lean-agentic/la10/fuzz.log; cat ~/assess/evidence/lean-agentic/la10/crash-triage.txt 2>/dev/null | head
cd ~/assess && tar czf /tmp/evidence-final.tgz $(find evidence -type f -size +20M | sed 's/^/--exclude=/') evidence && ls -la /tmp/evidence-final.tgz && gcloud storage cp /tmp/evidence-final.tgz gs://$B/out/evidence-final.tgz -q
