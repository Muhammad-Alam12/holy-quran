set -e
cd /workspace/work/holy-quran && git checkout -q -- assets/duas && git clean -fdq assets/duas && cd ..
python3 add_new.py && python3 match.py >/dev/null && python3 apply_urdu.py && python3 fill_exact.py && python3 finalize.py
python3 fix_names.py
python3 meta.py
