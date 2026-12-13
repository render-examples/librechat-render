# LibreChat on Render.
# Extends the pinned upstream image with a small start script that wires
# Render's generated secrets and private-network hosts into LibreChat's env.
# To upgrade LibreChat, bump this tag and redeploy.
FROM ghcr.io/librechat-ai/librechat:v0.8.9

USER root
# su-exec drops from root to the `node` user after the start script
# fixes ownership on the persistent disk.
RUN apk add --no-cache su-exec

COPY --chown=node:node librechat.yaml /app/librechat.yaml
COPY render-start.sh /usr/local/bin/render-start.sh
RUN chmod +x /usr/local/bin/render-start.sh

CMD ["/usr/local/bin/render-start.sh"]
