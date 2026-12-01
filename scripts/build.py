"""Build and check nlpict documentation directly from a source checkout."""
from contextlib import contextmanager
from pathlib import Path
import argparse
import os
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TYPST = os.environ.get("TYPST", "typst")
DOCUMENTATION = ("README.md", "docs/reference.md", "CONTRIBUTING.md")


@contextmanager
def checkout():
    with tempfile.TemporaryDirectory(prefix="nlpict-docs-") as directory:
        temporary = Path(directory)
        project = temporary / "nlpict"
        shutil.copytree(ROOT, project, ignore=shutil.ignore_patterns(".git", "build", "__pycache__"))
        yield temporary, project


def compile_file(source, output, temporary):
    output.parent.mkdir(parents=True, exist_ok=True)
    command = [TYPST, "compile", "--jobs", "1", "--root", str(temporary),
               "--package-path", str(temporary / "empty-packages"),
               "--package-cache-path", str(temporary / "empty-cache")]
    if output.suffix == ".png":
        command += ["--ppi", "160"]
    result = subprocess.run([*command, str(source), str(output)], capture_output=True, text=True)
    if result.returncode or result.stderr.strip():
        raise RuntimeError(f"{source}: compilation must succeed without warnings\n{result.stderr}")


def check_links(directory, document):
    source = directory / document
    for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", source.read_text()):
        if target.startswith(("http:", "https:", "#")):
            continue
        path = (source.parent / target.split("#", 1)[0]).resolve()
        if not path.is_relative_to(directory.resolve()) or not path.exists():
            raise RuntimeError(f"Missing or external documentation link in {document}: {target}")


def check_docs():
    with checkout() as (temporary, project):
        snippet_count = 0
        for document in DOCUMENTATION:
            check_links(project, document)
            blocks = re.finditer(r"^```(?:typ|typst)\n(.*?)^```", (project / document).read_text(), re.M | re.S)
            for match in blocks:
                body = match.group(1)
                header = "" if "#import " in body else '#import "nlpict/lib.typ": *\n'
                source = temporary / f"snippet-{snippet_count}.typ"
                source.write_text('#set page(width: 35cm, height: auto)\n#set text(font: "Helvetica")\n' + header + body)
                compile_file(source, temporary / f"snippet-{snippet_count}.pdf", temporary)
                snippet_count += 1
        compile_file(project / "docs/overview.typ", temporary / "overview.png", temporary)
        reviews = sorted((project / "tests/review").glob("*.typ"))
        for source in reviews:
            compile_file(source, temporary / (source.stem + ".pdf"), temporary)
        compile_file(project / "docs/catalogue.typ", temporary / "catalogue.pdf", temporary)
        print(f"Documentation checks passed: {snippet_count} README/reference snippets, {len(reviews)} review documents, "
              "standalone catalogue, README overview, documentation links, empty package cache.")


def catalogue():
    with checkout() as (temporary, project):
        compile_file(project / "docs/catalogue.typ", ROOT / "docs/catalogue.pdf", temporary)
    print("Built docs/catalogue.pdf")


def previews():
    with checkout() as (temporary, project):
        compile_file(project / "docs/overview.typ", ROOT / "docs/previews/overview.png", temporary)
    print("Built README overview: docs/previews/overview.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("check", "catalogue", "previews"))
    command = parser.parse_args().command
    {"check": check_docs, "catalogue": catalogue, "previews": previews}[command]()


if __name__ == "__main__":
    main()
