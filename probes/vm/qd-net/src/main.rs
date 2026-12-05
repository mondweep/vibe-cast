//! QD-05 driver: join the QuDAG network as an ordinary peer, subscribe to candidate topics, publish
//! vertex-like payloads, and report what the network does with them.
//! Usage: qd-net <listen-port> <bootstrap multiaddr> <n-messages>
use qudag_network::p2p::{NetworkConfig, P2PNode};
use std::time::Duration;
#[tokio::main]
async fn main() {
    let a: Vec<String> = std::env::args().collect();
    let cfg = NetworkConfig { listen_addrs: vec![format!("/ip4/0.0.0.0/tcp/{}", a[1])], bootstrap_peers: vec![a[2].clone()], ..Default::default() };
    let (mut node, h) = P2PNode::new(cfg).await.expect("node");
    node.start().await.expect("start");
    tokio::spawn(async move { let _ = node.run().await; });
    let _ = h.dial(a[2].parse().unwrap()).await;
    tokio::time::sleep(Duration::from_secs(8)).await;
    println!("local peer id {}  connected peers: {:?}", h.local_peer_id().await, h.connected_peers().await);
    let topics = ["qudag", "dag", "vertices", "consensus", "qudag/dag/1.0.0", "blocks", "transactions"];
    for t in topics { println!("subscribe {t}: {:?}", h.subscribe(t).await.map_err(|e| e.to_string())); }
    tokio::time::sleep(Duration::from_secs(5)).await;
    let n: usize = a[3].parse().unwrap();
    let mut ok = 0; let mut errs = std::collections::BTreeMap::new();
    for i in 0..n { for t in topics {
        match h.publish(t, format!("vertex-{i}-{t}").into_bytes()).await { Ok(()) => ok += 1, Err(e) => *errs.entry(e.to_string()).or_insert(0) += 1 }
    } tokio::time::sleep(Duration::from_millis(50)).await; }
    println!("publish ok={ok} errors={errs:?}");
    let deadline = tokio::time::Instant::now() + Duration::from_secs(10);
    let mut evs = std::collections::BTreeMap::new();
    while tokio::time::Instant::now() < deadline {
        if let Ok(Some(e)) = tokio::time::timeout(Duration::from_millis(500), h.next_event()).await { let k = format!("{e:?}"); *evs.entry(k.split(['(', ' ', '{']).next().unwrap().to_string()).or_insert(0) += 1; }
    }
    println!("events seen in 10s: {evs:?}");
}
