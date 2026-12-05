B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
which claude; claude --version
mkdir -p ~/.agentauth && chmod 700 ~/.agentauth
cat > /tmp/st.exp <<'X'
set timeout 900
log_user 1
spawn claude setup-token
expect {
  -re {(https://\S+)} { exp_continue -continue_timer }
  -nocase -re {paste.*code|code.*:} {}
  timeout { exit 2 }
}
set code ""
for {set i 0} {$i < 170} {incr i} {
  if {[file exists /tmp/claude-code.txt]} { set f [open /tmp/claude-code.txt]; set code [string trim [read $f]]; close $f; break }
  after 5000
}
if {$code eq ""} { exit 3 }
file delete /tmp/claude-code.txt
send -- "$code\r"
expect {
  -re {(sk-ant-oat[A-Za-z0-9_\-]+)} { set t $expect_out(1,string); set o [open $env(HOME)/.agentauth/token w 0600]; puts -nonewline $o $t; close $o; send_user "\nTOKEN_SAVED len=[string length $t]\n" }
  timeout { exit 4 }
  eof
}
X
( for i in $(seq 1 170); do gcloud storage cp gs://$B/in/claude-code.txt /tmp/claude-code.txt -q 2>/dev/null && gcloud storage rm gs://$B/in/claude-code.txt -q && break; sleep 5; done ) &
COLUMNS=500 expect /tmp/st.exp 2>&1 | sed -E 's/sk-ant-oat[A-Za-z0-9_-]+/<redacted-token>/g'
ls -la ~/.agentauth
