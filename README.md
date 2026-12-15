# LibreChat on Render

Deploy [LibreChat](https://github.com/danny-avila/LibreChat), an open-source chat UI for OpenAI, Anthropic, Google, and any OpenAI-compatible provider, to Render with one click.

[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/render-examples/librechat-render)

## What gets deployed

| Service | Type | Plan | Purpose |
| --- | --- | --- | --- |
| `librechat` | Web service (Docker) | Standard | LibreChat app and API. A 5 GB disk stores uploads and avatars. |
| `mongodb` | Private service | Starter | MongoDB 8 with auth enabled. A 10 GB disk stores users, conversations, and settings. |
| `meilisearch` | Private service | Starter | Full-text search over conversations. A 5 GB disk stores the index. |

The private services are reachable only over your Render private network.

## Deploy

1. Click **Deploy to Render**.
2. Enter at least one provider key: `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, or `GOOGLE_KEY`. Leave the others empty.
3. Click **Deploy Blueprint**. The first build takes a few minutes.
4. Open the `librechat` service URL and click **Sign up**. The first account you create is the admin.
5. Turn off public sign-up: in the `librechat` service's **Environment** tab, set `ALLOW_REGISTRATION` to `false` and save.

Render generates all other secrets for you: the JWT secrets, the MongoDB password, the Meilisearch master key, and `CREDS_SEED`. The start script derives LibreChat's `CREDS_KEY` and `CREDS_IV` from `CREDS_SEED`. These keys encrypt the API keys that users store, so don't change `CREDS_SEED` after the first deploy.

## Customize

- **Models and providers:** edit [`librechat.yaml`](librechat.yaml), commit, and redeploy. Add the API key for a custom endpoint as an env var on the `librechat` service and reference it as `${VAR_NAME}`. See the [config reference](https://www.librechat.ai/docs/configuration/librechat_yaml).
- **Other settings:** LibreChat reads any variable from its [`.env.example`](https://github.com/danny-avila/LibreChat/blob/main/.env.example). Add it in the `librechat` service's **Environment** tab.
- **Custom domain:** after you add it, set `DOMAIN_CLIENT` and `DOMAIN_SERVER` to `https://your.domain`. By default both use the service's `onrender.com` URL.
- **Upgrade LibreChat:** change the image tag in the [`Dockerfile`](Dockerfile) and redeploy. Read the [release notes](https://github.com/danny-avila/LibreChat/releases) first.

## How it works

The [`Dockerfile`](Dockerfile) starts from the pinned upstream image (`ghcr.io/librechat-ai/librechat`) and adds [`render-start.sh`](render-start.sh). On boot, the script:

- builds `MONGO_URI` from the MongoDB host and password, and `MEILI_HOST` from the Meilisearch host
- derives `CREDS_KEY` and `CREDS_IV` from `CREDS_SEED`
- sets `DOMAIN_CLIENT` and `DOMAIN_SERVER` to `RENDER_EXTERNAL_URL` if they aren't set
- links `/app/uploads` and `/app/client/public/images` to the disk, then starts LibreChat as the `node` user

## Notes

- A service with a disk can't scale to more than one instance, and its deploys have a short downtime. To scale out, switch `fileStrategy` to `s3` in `librechat.yaml` and remove the disk. Then add a Render Key Value instance, set `USE_REDIS=true`, `USE_REDIS_STREAMS=true`, and `REDIS_URI`, and remove `SCHEDULES_SINGLE_PROCESS`. With more than one instance and that flag still set, the schedulers interfere with each other.
- Scheduled prompts and agents work out of the box (`interface.schedules: true` in `librechat.yaml` plus `SCHEDULES_SINGLE_PROCESS=true`). Scheduled agents that pause for approval or ask the user a question also need Redis streams: add a Render Key Value instance, set `USE_REDIS=true`, `USE_REDIS_STREAMS=true`, and `REDIS_URI`, then remove `SCHEDULES_SINGLE_PROCESS`.
- File chat (RAG) isn't included. It needs LibreChat's [RAG API](https://github.com/danny-avila/rag_api) and Postgres with pgvector. You can add it as another private service plus a Render Postgres database.
- Back up MongoDB with Render [disk snapshots](https://render.com/docs/disks#disk-snapshots) or `mongodump`.

## License

This template is MIT licensed. LibreChat is [MIT licensed](https://github.com/danny-avila/LibreChat/blob/main/LICENSE).
