. ~/.elan/env; . ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/slean/Audit.lean gs://$B/probes2/slean/accepted_mutants.py ~/assess/probes/slean/ -q
E=~/assess/evidence/slean; cd ~/assess/src/slean
lake env lean ~/assess/probes/slean/Audit.lean 2>&1 | tee $E/sl02-axioms-all.txt | cut -c1-800
python3 -I ~/assess/probes/slean/accepted_mutants.py ~/assess/probes/slean/MutDensity.lean $E/sl03-mut-Density.txt | tee $E/sl03-accepted-density-mutants.txt
cp ~/assess/probes/slean/Mut*.lean $E/
sysctl kernel.apparmor_restrict_unprivileged_userns kernel.unprivileged_userns_clone 2>&1 | tee $E/userns-sysctl.txt
