# Fish Plugins Nix Repository Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create a Nix flake repository that packages fish shell plugins via nvfetcher, exposed through an overlay for easy NixOS/Home Manager integration.

**Architecture:** Single flake with overlay + devShell. `nvfetcher.toml` defines plugin sources, `nvfetcher` generates `_sources/generated.nix` with pinned hashes, the overlay transforms sources into `buildFishPlugin` derivations.

**Tech Stack:** Nix flakes, nvfetcher, fish shell plugin system

## Global Constraints

- All plugins use standard `buildFishPlugin` derivation (no custom build configs)
- `_sources/generated.nix` is committed for reproducibility without nvfetcher
- Plugin names use dashes (nvfetcher converts dots to dashes)
- Single overlay exposed as `overlays.default`
- DevShell supports: x86_64-linux, aarch64-linux, aarch64-darwin, x86_64-darwin

---

### Task 1: Initialize Git Repository and Project Structure

**Files:**
- Create: `.git/` (initialize repo)
- Create: `.gitignore`
- Create: `_sources/.gitkeep`

**Deliverable:** Empty git repo with `.gitignore` and `_sources/` directory tracked.

- [ ] **Step 1: Initialize git repository**

```bash
git init
```

- [ ] **Step 2: Create .gitignore**

```
_sources/*.tar.gz
_sources/*.zip
_sources/downloaded/
```

- [ ] **Step 3: Create _sources directory with .gitkeep**

```bash
mkdir -p _sources && touch _sources/.gitkeep
```

- [ ] **Step 4: Initial commit**

```bash
git add .gitignore _sources/.gitkeep
git commit -m "chore: initialize repository structure"
```

---

### Task 2: Create nvfetcher.toml with Sample Plugins

**Files:**
- Create: `nvfetcher.toml`

**Interfaces:**
- Produces: TOML file with plugin source definitions that `nvfetcher` reads to generate `_sources/generated.nix`

- [ ] **Step 1: Create nvfetcher.toml with sample plugins**

```toml
[fzf.fish]
fetch.github = "PatrickF1/fzf.fish"
branch = "main"

[done]
fetch.github = "franciscolourenco/done"
```

- [ ] **Step 2: Commit**

```bash
git add nvfetcher.toml
git commit -m "feat: add nvfetcher.toml with sample plugins"
```

---

### Task 3: Generate _sources/generated.nix

**Files:**
- Create: `_sources/generated.nix`
- Modify: `_sources/.gitkeep` (remove, replaced by generated.nix)

**Interfaces:**
- Consumes: `nvfetcher.toml` (Task 2)
- Produces: Nix file with fetcher derivations, consumed by flake.nix overlay

- [ ] **Step 1: Run nvfetcher to generate sources**

```bash
nix develop --command nvfetcher
```

This reads `nvfetcher.toml`, fetches latest commits, and writes `_sources/generated.nix`.

- [ ] **Step 2: Verify generated.nix exists and has valid structure**

```bash
cat _sources/generated.nix
```

Expected: Nix attrset with `fzf-fish` and `done` entries, each containing `src` with `fetchFromGitHub` calls including `rev` and `hash`.

- [ ] **Step 3: Remove .gitkeep, commit generated.nix**

```bash
rm _sources/.gitkeep
git add _sources/generated.nix && git rm _sources/.gitkeep
git commit -m "feat: generate initial source pins"
```

---

### Task 4: Create flake.nix with Overlay and DevShell

**Files:**
- Create: `flake.nix`

**Interfaces:**
- Consumes: `_sources/generated.nix` (Task 3)
- Produces: `overlays.default` (provides `myFishPlugins` attrset), `devShells` for 4 systems

- [ ] **Step 1: Create flake.nix**

```nix
{
  description = "Fish shell plugins packaged with nvfetcher";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }: {
    overlays.default = final: prev: {
      myFishPlugins = let
        sources = final.callPackage ./_sources/generated.nix {};
      in builtins.mapAttrs (name: source:
        final.fishPlugins.buildFishPlugin {
          inherit name;
          src = source.src;
        }
      ) sources;
    };

    devShells = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ] (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in pkgs.mkShell { packages = [ pkgs.nvfetcher ]; }
    );
  };
}
```

- [ ] **Step 2: Validate flake structure**

```bash
nix flake check
```

Expected: No errors. Flake evaluates successfully.

- [ ] **Step 3: Commit**

```bash
git add flake.nix
git commit -m "feat: add flake.nix with overlay and devShell"
```

---

### Task 5: Verify Plugin Builds

**Files:**
- No file changes

**Interfaces:**
- Consumes: `flake.nix` overlay (Task 4), `_sources/generated.nix` (Task 3)

- [ ] **Step 1: Build first plugin**

```bash
nix build .#myFishPlugins.fzf-fish
```

Expected: Build succeeds, output in `result/` directory.

- [ ] **Step 2: Build second plugin**

```bash
nix build .#myFishPlugins.done
```

Expected: Build succeeds.

- [ ] **Step 3: Verify plugin structure**

```bash
ls result/
```

Expected: Standard fish plugin structure with `share/fish/vendor_conf.d/` or similar.

---

### Task 6: Write README.md

**Files:**
- Create: `README.md`

**Interfaces:**
- Documents: All components from Tasks 1-5

- [ ] **Step 1: Create README.md**

```markdown
# nix-fish-plugins

Fish shell plugins packaged as a Nix flake with automatic version pinning via [nvfetcher](https://github.com/berberman/nvfetcher).

## Quick Start

Add this flake as an input to your Nix configuration:

```nix
{
  inputs.fish-plugins.url = "github:youruser/nix-fish-plugins";

  outputs = { self, nixpkgs, fish-plugins }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [{
        nixpkgs.overlays = [ fish-plugins.overlays.default ];
        programs.fish.plugins = [
          "fzf-fish"
          "done"
        ];
      }];
    };
  };
}
```

## Available Plugins

| Attribute | Source | Description |
|-----------|--------|-------------|
| `fzf-fish` | [PatrickF1/fzf.fish](https://github.com/PatrickF1/fzf.fish) | fzf integration for fish |
| `done` | [franciscolourenco/done](https://github.com/franciscolourenco/done) | Notification for long-running commands |

## Adding a Plugin

Edit `nvfetcher.toml` and add a new entry:

```toml
[my-plugin]
fetch.github = "owner/repo"
# Optional: branch = "main"
# Optional: version = "1.0.0"
```

Then run:

```bash
nix develop
nvfetcher
```

This updates `nvfetcher.toml` and regenerates `_sources/generated.nix`.

## Updating Plugins

```bash
nix develop
nvfetcher          # Update all plugins
nvfetcher done     # Update a single plugin
nvfetcher fetch    # Download sources for offline builds
```

## Using the Overlay

The flake exposes `overlays.default` which provides `myFishPlugins.<name>` for each plugin. Reference plugins by their attribute name (dots in TOML keys become dashes).
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add README with usage instructions"
```

---

### Task 7: Final Validation

**Files:**
- No file changes

- [ ] **Step 1: Run full flake check**

```bash
nix flake check
```

Expected: All checks pass.

- [ ] **Step 2: Verify devShell**

```bash
nix develop --command which nvfetcher
```

Expected: Prints path to nvfetcher binary.

- [ ] **Step 3: Verify overlay output**

```bash
nix eval .#myFishPlugins --apply builtins.attrNames
```

Expected: Lists plugin attribute names like `["done" "fzf-fish"]`.

- [ ] **Step 4: Review git log**

```bash
git log --oneline
```

Expected: Clean commit history matching the tasks above.
