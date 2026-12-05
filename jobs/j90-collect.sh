E=~/assess/evidence; ls $E $E/static $E/qudag | head -100
echo "== clippy"; for f in $(ls $E/qudag/*clippy* 2>/dev/null); do echo $f; grep -E "^error" $f | sort | uniq -c | sort -rn | head -10; done
echo "== deny"; for f in $(ls $E/qudag/*deny* 2>/dev/null); do echo $f; grep -E "^(error|warning)\[" $f | sort | uniq -c | sort -rn | head -15; done
echo "== vault"; ls $E/qudag/vault; tail -n 15 $E/qudag/vault/* 2>/dev/null | cut -c1-200 | head -80
