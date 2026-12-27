# Meowcoin Core in Docker

`meowcoind` and `meowcoin-cli` from a [Meowcoin Core](https://github.com/Meowcoin-Foundation/Meowcoin) release, for amd64 and arm64. It is the node behind the Meowcoin Core app for umbrelOS.

## The build

The image takes the release's Linux tarball for the target (`x86_64-linux-gnu` or `aarch64-linux-gnu`) and checks it against the digest pinned in the Dockerfile, so a replaced release asset fails the build instead of producing a different node. The runtime image is Debian bookworm-slim with `tini`.

```sh
docker buildx build --platform linux/amd64,linux/arm64 -t meowcoin-core:30.2.8 .
```

A new release needs `MEWC_VERSION` and both digests changed; the digests are in the release's `SHA256SUMS`.

The `Publish image` workflow builds both platforms and pushes `ghcr.io/<owner>/meowcoin-core:<version>`.

## Running

```sh
docker run -d -p 8788:8788 -v mewc:/data/meowcoin \
  -e RPC_USER=mewc -e RPC_PASS=change-me ghcr.io/cdonnachie/meowcoin-core:30.2.8
```

The container writes `meowcoin.conf` from the environment at each start and appends `user.conf` from the data directory, which is created once with a memory setting. Arguments after the image name go to `meowcoind` on its first start.

| Variable | Default | Meaning |
|---|---|---|
| `MEWC_NETWORK` | `main` | `main`, `test` or `regtest` |
| `RPC_USER`, `RPC_PASS` | required | RPC credentials |
| `P2P_PORT`, `RPC_PORT` | 8788, 9766 (testnet 4569, 19766; regtest 18444, 18443) | Ports |
| `RPC_ALLOW` | none | A subnet allowed to use RPC, besides localhost |
| `SETTINGS_FILE` | `/data/settings/settings.conf` | Settings a dashboard may write: `listen`, `maxconnections`, `maxuploadtarget`, `blocksonly`, `dbcache` and `maxmempool`, plain numbers only |

The RPC port is always set: Meowcoin Core 30 kept Bitcoin's default of 8332.

`meowcoin-cli` in the container already points at the data directory: `docker exec NAME meowcoin-cli getblockchaininfo`.

Stopping the node over RPC restarts it with the current settings, which is how a settings page applies them; stopping the container stops it for good.

## Mining

`getblocktemplate` hands out MeowPoW work, which is what the Meowcoin Solo Pool uses. Scrypt merge-mining work comes from `createauxblock` and `getauxblock` instead. `auxpow=1` in `user.conf` makes Scrypt the default algorithm for `getmininginfo` and `getnetworkhashps`.

## Licence

MIT, as Meowcoin Core.
