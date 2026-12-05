. ~/.cargo/env; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp -r gs://$B/probes2/* ~/assess/probes/ -q
E=~/assess/evidence/qudag/net; mkdir -p $E; Q=~/assess/src/qudag/target/release/qudag
cd ~/assess/probes/qd-exchange && cargo build --release 2>&1 | grep -E '^error|Finished' -A6 && ./target/release/qd-exchange | tee ~/assess/evidence/qudag/qd16-vouchers.txt
cd ~/assess/probes/qd-net && cargo build --release 2>&1 | grep -E '^error|Finished' -A6
# QD-04b / Dockerfile CMD check
$Q start --config /tmp/x.toml > $E/docker-cmd-start-config.txt 2>&1; echo "qudag start --config rc=$?" | tee -a $E/docker-cmd-start-config.txt
grep -rn "enable_quic" ~/assess/src/qudag/core/network/src/*.rs | tee $E/quic-flag-usage.txt
# 5-node cluster in docker, binary bind-mounted
docker network rm qd >/dev/null 2>&1; docker network create --subnet 172.30.0.0/24 qd
BR=br-$(docker network inspect qd -f '{{.Id}}' | cut -c1-12)
sudo tshark -i $BR -w /tmp/qd-handshake.pcapng -a duration:60 > /dev/null 2>&1 &
sleep 2
for i in 1 2 3 4 5; do
  P=""; [ $i -gt 1 ] && P="--peer /ip4/172.30.0.11/tcp/4001"
  docker run -d --name qd$i --net qd --ip 172.30.0.1$i --cap-add NET_ADMIN -e RUST_LOG=debug -v $Q:/usr/local/bin/qudag:ro ubuntu:24.04 qudag start --port 4001 --data-dir /data $P
  sleep 2
done
sleep 20
docker exec qd2 qudag status > $E/status-rpc.txt 2>&1; echo "status rc=$?" >> $E/status-rpc.txt
~/assess/probes/qd-net/target/release/qd-net 4999 /ip4/172.30.0.11/tcp/4001 20 2>&1 | tee $E/qd-net-publish.txt
sleep 35
wait
sudo chown assess /tmp/qd-handshake.pcapng; cp /tmp/qd-handshake.pcapng $E/
tshark -r $E/qd-handshake.pcapng -Y 'tcp.port==4001 && tcp.len>0' -T fields -e frame.number -e ip.src -e ip.dst -e tcp.len -e data.data 2>/dev/null | head -40 | cut -c1-200 > $E/handshake-first-packets.txt
tshark -r $E/qd-handshake.pcapng -Y 'tcp.port==4001' -x 2>/dev/null | grep -aoE '/(multistream|noise|yamux|tls|quic|ml-kem|kyber|meshsub|ipfs|kad|libp2p)[A-Za-z0-9/._-]*' | sort | uniq -c | tee $E/handshake-protocol-ids.txt
for i in 1 2 3 4 5; do docker logs qd$i > $E/node$i-a.log 2>&1; done
grep -h "heartbeat" $E/node*-a.log | tail -5; grep -hc "Peer connected" $E/node*-a.log; grep -hiE "onion|circuit|ml-kem|mlkem|consensus|finality|vote" $E/node*-a.log | sort | uniq -c | sort -rn | head -10 | tee $E/live-path-keywords.txt
# netem: 30% loss + 200ms±50 delay on node3; partition {4,5} from {1,2,3}; then heal
P3=$(docker inspect -f '{{.State.Pid}}' qd3); sudo nsenter -t $P3 -n tc qdisc add dev eth0 root netem loss 30% delay 200ms 50ms
for i in 4 5; do Pi=$(docker inspect -f '{{.State.Pid}}' qd$i); for j in 1 2 3; do sudo nsenter -t $Pi -n iptables -A INPUT -s 172.30.0.1$j -j DROP; sudo nsenter -t $Pi -n iptables -A OUTPUT -d 172.30.0.1$j -j DROP; done; done
~/assess/probes/qd-net/target/release/qd-net 4998 /ip4/172.30.0.13/tcp/4001 10 2>&1 | tee $E/qd-net-during-faults.txt
sleep 60
for i in 4 5; do Pi=$(docker inspect -f '{{.State.Pid}}' qd$i); sudo nsenter -t $Pi -n iptables -F; done; sudo nsenter -t $P3 -n tc qdisc del dev eth0 root
sleep 60
for i in 1 2 3 4 5; do docker logs qd$i > $E/node$i.log 2>&1; echo "node$i: $(grep -c 'Peer connected' $E/node$i.log) connects, $(grep -c 'Peer disconnected' $E/node$i.log) disconnects, $(grep -c 'Received message' $E/node$i.log) gossip msgs, last heartbeat: $(grep heartbeat $E/node$i.log | tail -1)"; done | tee $E/cluster-summary.txt
# QD-07 dark domains across nodes
docker exec qd1 qudag address register testprobe.dark > $E/dark-register.txt 2>&1; echo "rc=$?" >> $E/dark-register.txt
docker exec qd2 qudag address resolve testprobe.dark > $E/dark-resolve-other-node.txt 2>&1; echo "rc=$?" >> $E/dark-resolve-other-node.txt
docker exec qd1 qudag address resolve testprobe.dark > $E/dark-resolve-same-node.txt 2>&1; echo "rc=$?" >> $E/dark-resolve-same-node.txt
docker exec qd3 qudag address register testprobe.dark > $E/dark-register-conflict.txt 2>&1; echo "rc=$?" >> $E/dark-register-conflict.txt
tail -n 4 $E/dark-*.txt
for i in 1 2 3 4 5; do docker rm -f qd$i >/dev/null; done; docker network rm qd
# QD-08 vault
V=~/assess/evidence/qudag/vault; mkdir -p $V; export HOME_BAK=$HOME
chmod +x ~/assess/probes/vault.exp; cd /tmp
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' init --force > $V/init.txt 2>&1; echo "init rc=$?" >> $V/init.txt
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' add probe-entry -u alice --generate > $V/add.txt 2>&1; echo "add rc=$?" >> $V/add.txt
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' get probe-entry --show > $V/get-right.txt 2>&1; echo "get(right pw) rc=$?" >> $V/get-right.txt
~/assess/probes/vault.exp $Q 'wrong-password' get probe-entry --show > $V/get-wrong.txt 2>&1; echo "get(wrong pw) rc=$?" >> $V/get-wrong.txt
tail -n 6 $V/*.txt
find ~/.qudag ~/.config/qudag ~/.local/share/qudag -type f 2>/dev/null | tee $V/files.txt
for f in $(cat $V/files.txt); do echo "== $f"; strings -n 6 $f | grep -iE 'alice|probe-entry|Correct-Horse|argon|m=|t=|p=' | head; done | tee $V/strings.txt
