"""REA plugin: skills and an MCP server for reverse engineering."""

from pathlib import Path


def register(ctx):
    # Hermes has no public call to add an MCP server, so use the loader it has
    # for plugins without Python code.
    from hermes_cli.plugins import LoadedPlugin
    from hermes_cli.plugins_manifest import portable_plugin_manifest

    manifest = portable_plugin_manifest(Path(__file__).parent, "entrypoint", "")
    loaded = LoadedPlugin(manifest=manifest)
    ctx._manager._load_portable_plugin(manifest, loaded)
    if loaded.error:
        raise RuntimeError(loaded.error)
