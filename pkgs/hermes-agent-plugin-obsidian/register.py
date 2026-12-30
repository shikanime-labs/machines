"""Obsidian plugin: skills for working with local vaults."""

from pathlib import Path


def register(ctx):
    for skill in sorted(Path(__file__).parent.glob("skills/*/SKILL.md")):
        ctx.register_skill(skill.parent.name, skill)
