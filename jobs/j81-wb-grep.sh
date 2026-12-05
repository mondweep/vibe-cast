cd ~/assess/src/rvm 2>/dev/null || cd ~/assess/src/*workbench* ; pwd
grep -rnE "wisp server|guest network offline|wispUrl|wisp_url|\?wisp|wisp=" --include=*.js --include=*.mjs --include=*.ts --include=*.html . 2>/dev/null | grep -v node_modules | head -40
grep -rn "BENCH_PROXY_SPKI\|ignore-certificate" . --include=*.js --include=*.mjs --include=*.ts 2>/dev/null | grep -v node_modules | head
