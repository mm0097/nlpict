.PHONY: check check-docs examples catalogue previews

TYPST ?= typst
export TYPST

check:
	python3 scripts/check.py

check-docs: check
	python3 scripts/build.py check

catalogue:
	python3 scripts/build.py catalogue

examples:
	python3 scripts/build.py examples

previews:
	python3 scripts/build.py previews
