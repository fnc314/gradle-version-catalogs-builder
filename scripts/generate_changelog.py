#!/usr/bin/env python3
"""Generates CHANGELOG.md organized by version/X.Y.Z sections from git history."""

from __future__ import annotations

import argparse
import html
import re
import subprocess
from datetime import date
from pathlib import Path

RELEASE_BUMP_RE = re.compile(r"^chore\(release\):\s*bump version to\s+", re.IGNORECASE)
CHANGELOG_START_MARKER = "<!-- CHANGELOG:START -->"
CHANGELOG_END_MARKER = "<!-- CHANGELOG:END -->"


def parse_semver(tag_or_version: str) -> tuple[int, ...]:
    """Parses a version/X.Y.Z or X.Y.Z string into an integer tuple for sorting."""
    clean = tag_or_version.strip().removeprefix("version/").removeprefix("v")
    parts: list[int] = []
    for part in clean.split("."):
        m = re.match(r"^\d+", part)
        parts.append(int(m.group(0)) if m else 0)
    return tuple(parts)


def run_git(repo_root: Path, *args: str) -> str:
    """Executes a git command inside the repository root and returns stripped stdout."""
    proc = subprocess.run(
        ["git", *args],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=True,
    )
    return proc.stdout


def get_version_tags(repo_root: Path) -> list[str]:
    """Lists all version/* tags sorted ascending by semantic version."""
    raw = run_git(repo_root, "tag", "--no-column", "-l", "version/*")
    tags = [line.strip() for line in raw.splitlines() if line.strip()]
    tags.sort(key=parse_semver)
    return tags


def get_tag_date(repo_root: Path, ref: str) -> str:
    """Returns the YYYY-MM-DD commit/tag date for a git ref."""
    out = run_git(repo_root, "log", "-1", "--format=%cs", ref).strip()
    return out or date.today().isoformat()


def get_commit_subjects(repo_root: Path, rev_range: str) -> list[str]:
    """Fetches non-merge commit subjects for a revision range, filtering pure release bumps unless empty."""
    raw = run_git(repo_root, "log", "--no-merges", "--format=%s", rev_range)
    all_subjects = [line.strip() for line in raw.splitlines() if line.strip()]
    filtered = [subj for subj in all_subjects if not RELEASE_BUMP_RE.match(subj)]
    return filtered if filtered else all_subjects


def format_release_section(version_tag: str, release_date: str, commits: list[str], max_commits: int) -> list[str]:
    """Formats a single version/X.Y.Z release section with truncation at max_commits."""
    lines: list[str] = [f"## {version_tag} ({release_date})", ""]
    if not commits:
        lines.append("- Initial baseline release")
    elif len(commits) <= max_commits:
        for subj in commits:
            lines.append(f"- {subj}")
    else:
        for subj in commits[:max_commits]:
            lines.append(f"- {subj}")
        omitted = len(commits) - max_commits
        label = "commit" if omitted == 1 else "commits"
        lines.append(f"- *...and {omitted} additional {label} omitted*")
    lines.append("")
    return lines


def collect_sections(
    repo_root: Path,
    next_version: str | None = None,
    next_date: str | None = None,
) -> list[tuple[str, str, list[str]]]:
    """Collects (version_tag, release_date, commits) tuples ordered oldest to newest."""
    tags = get_version_tags(repo_root)
    sections: list[tuple[str, str, list[str]]] = []

    prev_tag: str | None = None
    for tag in tags:
        rev_range = tag if prev_tag is None else f"{prev_tag}..{tag}"
        tag_date = get_tag_date(repo_root, tag)
        commits = get_commit_subjects(repo_root, rev_range)
        sections.append((tag, tag_date, commits))
        prev_tag = tag

    if next_version:
        clean_next = next_version.strip().removeprefix("version/").removeprefix("v")
        next_tag = f"version/{clean_next}"
        if next_tag not in tags:
            rev_range = "HEAD" if prev_tag is None else f"{prev_tag}..HEAD"
            resolved_date = next_date or date.today().isoformat()
            commits = get_commit_subjects(repo_root, rev_range)
            sections.append((next_tag, resolved_date, commits))

    return sections


def generate_changelog_markdown(
    repo_root: Path,
    max_commits: int = 20,
    next_version: str | None = None,
    next_date: str | None = None,
) -> str:
    """Builds the complete CHANGELOG.md contents ordered newest to oldest."""
    sections = collect_sections(repo_root, next_version=next_version, next_date=next_date)
    lines: list[str] = [
        "# Changelog",
        "",
        "All notable changes across tagged `version/X.Y.Z` releases are listed below from newest to oldest. "
        f"Each release lists up to {max_commits} commit messages, with omitted historical commits summarized on the 21st bullet.",
        "",
    ]

    for version_tag, release_date, commits in reversed(sections):
        lines.extend(format_release_section(version_tag, release_date, commits, max_commits))

    content = "\n".join(lines).rstrip() + "\n"
    if next_version:
        clean_next = next_version.strip().removeprefix("version/").removeprefix("v")
        expected_tag = f"version/{clean_next}"
        first_release = re.search(r"^## ([^\r\n]+)$", content, re.MULTILINE)
        if first_release is None or not first_release.group(1).startswith(f"{expected_tag} ("):
            raise RuntimeError(
                f"Expected first release section to be '{expected_tag} (...)', got: "
                f"{first_release.group(1) if first_release else '<none>'}"
            )
    return content


def render_changelog_html(sections: list[tuple[str, str, list[str]]], max_commits: int = 20) -> str:
    """Renders changelog sections as semantic HTML for embedding between markers."""
    blocks: list[str] = []
    for version_tag, release_date, commits in reversed(sections):
        heading = html.escape(f"{version_tag} ({release_date})")
        items: list[str] = []
        if not commits:
            items.append("          <li>Initial baseline release</li>")
        elif len(commits) <= max_commits:
            for subj in commits:
                items.append(f"          <li>{html.escape(subj)}</li>")
        else:
            for subj in commits[:max_commits]:
                items.append(f"          <li>{html.escape(subj)}</li>")
            omitted = len(commits) - max_commits
            label = "commit" if omitted == 1 else "commits"
            items.append(f"          <li><em>...and {omitted} additional {label} omitted</em></li>")
        blocks.append(
            "        <article class=\"changelog-release\">\n"
            f"          <h3>{heading}</h3>\n"
            "          <ul>\n"
            + "\n".join(items)
            + "\n          </ul>\n"
            "        </article>"
        )
    return "\n".join(blocks)


def update_html_target(html_path: Path, rendered_html: str) -> None:
    """Replaces content between CHANGELOG markers in an HTML file."""
    text = html_path.read_text(encoding="utf-8")
    pattern = re.compile(
        rf"({re.escape(CHANGELOG_START_MARKER)})(.*?)({re.escape(CHANGELOG_END_MARKER)})",
        re.DOTALL,
    )
    if not pattern.search(text):
        raise RuntimeError(
            f"Missing {CHANGELOG_START_MARKER} ... {CHANGELOG_END_MARKER} markers in {html_path}"
        )
    updated = pattern.sub(rf"\1\n{rendered_html}\n        \3", text, count=1)
    html_path.write_text(updated, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate CHANGELOG.md from git version/* tags.")
    parser.add_argument("--repo-root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--output", type=Path, default=None, help="Output path (defaults to <repo-root>/CHANGELOG.md)")
    parser.add_argument("--max-commits", type=int, default=20, help="Maximum commits per release section")
    parser.add_argument("--next-version", type=str, default=None, help="Pending release version (e.g. 1.2.0)")
    parser.add_argument("--next-date", type=str, default=None, help="Pending release date (YYYY-MM-DD)")
    parser.add_argument(
        "--html-target",
        type=Path,
        action="append",
        default=[],
        help="HTML file containing <!-- CHANGELOG:START --> / <!-- CHANGELOG:END --> markers to update",
    )
    args = parser.parse_args()

    repo_root = args.repo_root.resolve()
    output_path = (args.output or (repo_root / "CHANGELOG.md")).resolve()
    markdown = generate_changelog_markdown(
        repo_root=repo_root,
        max_commits=args.max_commits,
        next_version=args.next_version,
        next_date=args.next_date,
    )
    output_path.write_text(markdown, encoding="utf-8")

    if args.html_target:
        sections = collect_sections(repo_root, next_version=args.next_version, next_date=args.next_date)
        rendered_html = render_changelog_html(sections, max_commits=args.max_commits)
        for target in args.html_target:
            resolved_target = target if target.is_absolute() else (repo_root / target)
            update_html_target(resolved_target, rendered_html)


if __name__ == "__main__":
    main()
