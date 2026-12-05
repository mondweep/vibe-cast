set -x
pipx install semgrep; pipx ensurepath; ~/.local/bin/semgrep --version
python3 -m venv ~/assess/venv; . ~/assess/venv/bin/activate
pip install -U pip wheel
pip install kyber-py dilithium-py sympy hypothesis qiskit qiskit-aer numpy
pip install liboqs-python && python -c "import oqs; print(oqs.get_enabled_kem_mechanisms()[:5])" || echo "LIBOQS: liboqs-python install/build FAILED; using kyber-py/dilithium-py only"
pip freeze > ~/assess/evidence/pip-freeze.txt
