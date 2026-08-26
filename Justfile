build PLUGIN:
  nix build .#{{ PLUGIN }}

update PLUGIN="":
  nvfetcher {{ PLUGIN }}

download:
  nvfetcher fetch
