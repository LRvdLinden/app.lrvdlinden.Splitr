#!/usr/bin/env python3
"""Zoekt alle lokaliseerbare teksten in de Swift-code (voor controle van de String Catalog)."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIRS = ["Splitr", "Shared", "SplitrWatch", "SplitrWidget", "SplitrShare"]

CALLS = (r"Text|Label|Button|Section|Picker|TextField|DatePicker|navigationTitle|confirmationDialog|alert|"
         r"ContentUnavailableView|configurationDisplayName|description|Toggle|sourceButton|sourceLabel|section|"
         r"AmountRow\(title:|LocalizedStringKey")
LIT = r'"((?:[^"\\]|\\.)*)"'
CALL_RE = re.compile(r"(?<![\w.])(?:\.)?(?:" + CALLS + r")\(\s*(?:title:\s*)?" + LIT)
EXTRA_RE = re.compile(r"(?:title|text): " + LIT)
CASE_RE = re.compile(r'case \.\w+: ' + LIT)
TUPLE_RE = re.compile(r'\("[\w.\-]+", ' + LIT + r',\s*\n?\s*' + LIT + r'\)')
RET_RE = re.compile(r'return ' + LIT)
LOC_RE = re.compile(r'String\(localized: ' + LIT)

INT_EXPR = {"ledger.debtors.count", "ledger.openBillCount", "ledger.draftCount", "days", "person.open.count", "bills.count", "Ledger.daysSince(entry.bill.date)", "bill.unassignedItems.count", "people", "paid", "others.count", "open", "count", "bill.unassignedItems.count"}


def normalize(s):
    def repl(m):
        expr = m.group(1)
        return "%lld" if expr in INT_EXPR else "%@"
    return re.sub(r"\\\(([^()]*(?:\([^()]*\))?[^()]*)\)", repl, s)


def keys():
    found = {}
    for d in DIRS:
        for base, _, files in os.walk(os.path.join(ROOT, d)):
            for f in files:
                if not f.endswith(".swift") or f == "MoreAppsCard.swift":
                    continue
                path = os.path.join(base, f)
                src = open(path).read()
                for rx in (CALL_RE, EXTRA_RE, CASE_RE, RET_RE, LOC_RE):
                    for m in rx.finditer(src):
                        k = m.group(1)
                        line = src[:m.start()].count("\n") + 1
                        ctx = src[max(0, m.start() - 12):m.start() + 20]
                        if "verbatim" in ctx or not re.search(r"[A-Za-z]", k):
                            continue
                        found.setdefault(normalize(k), f"{os.path.relpath(path, ROOT)}:{line}")
                for m in TUPLE_RE.finditer(src):
                    for k in m.groups():
                        found.setdefault(normalize(k), os.path.relpath(path, ROOT))
    return found


if __name__ == "__main__":
    for k, where in sorted(keys().items()):
        print(f"{k!r:90} {where}")
    print(len(keys()), file=sys.stderr)
