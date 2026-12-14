"""Require every listed test instance to execute and pass on one backend.

usage: laws-verdict.py LIST_JSON LIST_STATUS RUN_JSON RUN_STATUS BACKEND LINE
"""
import json
import sys

list_path, list_status, run_path, run_status, backend, line = sys.argv[1:]


def load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError) as error:
        return {"unreadable": str(error)}


def refused(doc, what):
    print(f"::error::{what} for `{line}` was refused")
    print(json.dumps({k: doc.get(k) for k in ("exit", "outcome", "error", "diagnostics", "unreadable") if k in doc}, indent=2))


listed_doc = load(list_path)
ran_doc = load(run_path)
listed = listed_doc.get("result") or {}
ran = ran_doc.get("result") or {}
if "tests" not in listed:
    refused(listed_doc, "the test list")
    sys.exit(1)
if "tests" not in ran:
    refused(ran_doc, "the law run")
    sys.exit(1)


def key(test):
    return (test["definition"], test.get("seed"))


expected = [key(t) for t in listed["tests"]]
results = {}
for test in ran["tests"]:
    if test.get("engine") == backend:
        results.setdefault(key(test), []).append(test)

executed = 0
problems = []
for k in expected:
    name = k[0] if k[1] is None else f"{k[0]} seed {k[1]}"
    runs = results.pop(k, [])
    if len(runs) != 1:
        problems.append(f"{name}: {len(runs)} {backend} results")
        continue
    test = runs[0]
    if test.get("source") != "executed":
        problems.append(f"{name}: {test.get('source')}, not executed")
        continue
    if not test.get("passed"):
        failure = test.get("failure") or {}
        detail = failure.get("detail") or ("timed out" if test.get("timed_out") else f"exit {test.get('status')}")
        problems.append(f"{name}: {failure.get('kind', 'failed')} {detail} at {failure.get('site', '?')}")
        if test.get("repro"):
            problems.append(f"  repro: {test['repro']}")
        if test.get("stdout"):
            problems.append("  stdout: " + test["stdout"].rstrip().replace("\n", "\n          "))
        continue
    executed += 1
for k, runs in results.items():
    problems.append(f"{k[0]}: ran on {backend} but was not listed")

print(f"{line} ({backend}): {executed} executed of {len(expected)} expected")
print(f"summary: {json.dumps(ran.get('summary'))}")
for problem in problems:
    print(problem)
ok = (expected and executed == len(expected) and not problems
      and list_status == "0" and run_status == "0")
if not expected:
    print(f"::error::`{line}` lists no tests")
elif not ok:
    print(f"::error::`{line}` ({backend}): {executed} executed of {len(expected)} expected")
sys.exit(0 if ok else 1)
