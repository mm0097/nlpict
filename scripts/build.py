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
PREVIEWS = {
    "dependencies": ("dependencies",),
    "embeddings": ("embedding",),
    "lstm": ("lstm",),
    "attention": ("attention",),
    "transformer": ("transformer-overview",),
    "teaching": ("highlight", "blank"),
}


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
        command += ["--ppi", "180"]
    result = subprocess.run([*command, str(source), str(output)], capture_output=True, text=True)
    if result.returncode or result.stderr.strip():
        raise RuntimeError(f"{source}: compilation must succeed without warnings\n{result.stderr}")


def check_links(directory):
    for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", (directory / "README.md").read_text()):
        if target.startswith(("http:", "https:", "#")):
            continue
        path = (directory / target).resolve()
        if not path.is_relative_to(directory.resolve()) or not path.exists():
            raise RuntimeError(f"Missing or external README link: {target}")


def check_docs():
    with checkout() as (temporary, project):
        check_links(project)
        readme = (project / "README.md").read_text()
        blocks = list(re.finditer(r"^```(?:typ|typst)\n(.*?)^```", readme, re.M | re.S))
        for index, match in enumerate(blocks):
            body = match.group(1)
            header = "" if "#import " in body else '#import "nlpict/lib.typ": *\n'
            source = temporary / f"readme-{index}.typ"
            source.write_text('#set page(width: 35cm, height: auto)\n#set text(font: "Helvetica")\n' + header + body)
            compile_file(source, temporary / f"readme-{index}.pdf", temporary)
        examples = sorted((project / "examples").glob("*.typ"))
        for source in examples:
            compile_file(source, temporary / (source.stem + ".pdf"), temporary)
        compile_file(project / "docs/catalogue.typ", temporary / "catalogue.pdf", temporary)
        print(f"Documentation checks passed: {len(blocks)} README snippets, {len(examples)} examples, "
              "standalone catalogue, README links and PNG previews, empty package cache.")


def catalogue():
    with checkout() as (temporary, project):
        compile_file(project / "docs/catalogue.typ", ROOT / "docs/catalogue.pdf", temporary)
    print("Built docs/catalogue.pdf")


def examples():
    with checkout() as (temporary, project):
        for source in sorted((project / "examples").glob("*.typ")):
            for extension in ("png", "svg"):
                compile_file(source, ROOT / "build" / f"{source.stem}-{{p}}.{extension}", temporary)
    print("Built example PNGs and SVGs in build/")


def previews():
    with checkout() as (temporary, project):
        for name, samples in PREVIEWS.items():
            body = '#import "nlpict/lib.typ": *\n#set page(width: auto, height: auto, margin: 12pt, fill: white)\n#set text(font: "Helvetica", size: 11pt)\n'
            if len(samples) > 1:
                body += '#grid(columns: (auto, auto), column-gutter: 18pt,\n'
            for sample in samples:
                content = (project / "docs/examples" / f"{sample}.typ").read_text()
                if len(samples) > 1:
                    title = "Highlight and dim" if sample == "highlight" else "Blank answers"
                    body += '[#text(weight: "bold")[' + title + ']\n#v(8pt)\n#block[\n' + content + '\n]],\n'
                else:
                    body += '#block[\n' + content + '\n]\n'
            if len(samples) > 1:
                body += ')\n'
            source = temporary / f"preview-{name}.typ"
            source.write_text(body)
            compile_file(source, ROOT / "docs/previews" / f"{name}.png", temporary)
    print(f"Built {len(PREVIEWS)} README PNG previews in docs/previews/")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("check", "catalogue", "examples", "previews"))
    command = parser.parse_args().command
    {"check": check_docs, "catalogue": catalogue, "examples": examples, "previews": previews}[command]()


if __name__ == "__main__":
    main()
