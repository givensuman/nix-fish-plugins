build PLUGIN:
    nix build .#{{ PLUGIN }}

check:
    nix flake check --print-build-logs

# Update every plugin, or only the one named.
update PLUGIN="":
    nvfetcher {{ if PLUGIN == "" { "" } else { "-f '^" + PLUGIN + "$'" } }}
