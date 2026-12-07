# stage.ocelot.social

stage.ocelot.social

## What stage runs

`OCELOT_VERSION` in [`.env`](.env) says which ocelot.social images stage builds its branded images on. ocelot.social calls this repo's [publish workflow](.github/workflows/publish.yml) for every branch whose images are new in its registry, with the branch and the commit. This repo decides, in [`scripts/ocelot-version.sh`](scripts/ocelot-version.sh), whether `.env` asks for them:

| `OCELOT_VERSION` | stage builds and rolls out |
| --- | --- |
| `release-please--branches--master--components--ocelot-social` (default) | every commit of the next release: release-please moves the branch with every merge into master |
| a branch name, e.g. `fix-11083-audio-playout-guard` | every commit pushed to that branch |
| `sha-<commit>` (7 to 40 hex digits) | that commit, once |
| anything else (a version, a moving tag) | only on a push of this repo or a start by hand |

Calls for other branches are skipped. A build on a call from ocelot.social takes the commit's immutable `sha-<40 hex>` tag, so the image label `ocelot-version` names the commit that runs. A push of this repo builds on `OCELOT_VERSION` as it stands.

- **Switching:** change `OCELOT_VERSION`, then commit and push. The push builds the new value at once, and the calls from ocelot.social follow it from then on. A `sha-…` whose images are not there yet fails on the push. It is built when ocelot.social calls for it.
- **By hand:** Actions → publish → Run workflow. Leave `ocelot-version` empty to build `.env`'s version, or give a tag to build that once, whatever `.env` says. The next call that `.env` asks for replaces it.
- **Back to normal:** set `OCELOT_VERSION` back to the release-please branch. A pinned commit stays until then, even when ocelot.social merges.
- **Not covered** ([Ocelot-Social#11301](https://github.com/Ocelot-Social-Community/Ocelot-Social/issues/11301)): the Helm charts always come from ocelot.social's master (`flux/staging/ocelot-chart.yaml`), and neo4j runs its `master` image (`flux/staging/neo4j.yaml`). A branch that changes either is not fully represented on stage. Database migrations a branch brings along stay when stage switches back.
