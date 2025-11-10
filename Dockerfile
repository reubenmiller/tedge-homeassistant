ARG BUILD_FROM
FROM $BUILD_FROM

# ARG DATA_DIR=/data/tedge
# Match default tedge uid/gid used by Yocto images
ARG USERID=999
ARG GROUPID=992

# Notes: ca-certificates is required for the initial connection with c8y, otherwise the c8y cert is not trusted
# to test out the connection. But this is only needed for the initial connection, so it seems unnecessary
RUN apk add --no-cache \
        jq \
        curl \
        shadow \
        sudo

# Copy data for add-on
# COPY run.sh /
# RUN chmod a+x /run.sh

RUN wget -O - https://thin-edge.io/install.sh | sh -s

# Add custom service definitions (e.g. s6-overlay) and community plugins
RUN rm -f /etc/tedge/system.toml
RUN wget -O - https://thin-edge.io/install-services.sh | sh -s -- s6_overlay \
    && apk add --no-cache \
        tedge-command-plugin \
        tedge-apk-plugin \
    # Support updating from older images which still use the deprecated self type
    && ln -s /usr/bin/tedge-container /etc/tedge/sm-plugins/self

# Set an explicit uid and gid to allow better control
# when sharing files/sockets from the host to the non-root user
# running in the container
# Set permissions of all files under /etc/tedge
# TODO: Can thin-edge.io set permissions during installation?
RUN usermod -u "$USERID" tedge \
    && groupmod -g "$GROUPID" tedge \
    # create empty folder so basic auth credentials can be mounted to it
    && mkdir -p /etc/tedge/credentials \
    && chown -R tedge:tedge /etc/tedge \
    && chown -R tedge:tedge /var/tedge \
    && echo "tedge  ALL = (ALL) NOPASSWD:SETENV: /usr/bin/tedge, /etc/tedge/sm-plugins/[a-zA-Z0-9]*, /bin/sync, /sbin/init, /usr/bin/tedgectl, /bin/kill, /usr/bin/tedge-container, /usr/bin/docker, /usr/bin/podman, /usr/bin/podman-remote, /usr/bin/podman-compose" >/etc/sudoers.d/tedge \
    && echo "tedge  ALL = (ALL) NOPASSWD:SETENV: /usr/bin/tedge-write /etc/*" >> /etc/sudoers.d/tedge \
    && echo "tedge  ALL = (ALL) NOPASSWD:SETENV: /usr/bin/fix-permissions.sh" >> /etc/sudoers.d/tedge-fix-permissions

# mosquitto configuration
# RUN mkdir -p "$DATA_DIR" \
#     && chown -R tedge:tedge "$DATA_DIR"

WORKDIR /
COPY rootfs /

# Add custom thin-edge.io configuration (e.g. plugin config)
# COPY files/tedge/tedge.toml /etc/tedge/
# COPY files/tedge/plugins/*.toml /etc/tedge/plugins/
# COPY files/tedge/c8y_RemoteAccessConnect /etc/tedge/operations/c8y/
# COPY files/tedge/c8y_RemoteAccessConnect /etc/tedge/operations/c8y/
# COPY files/tedge/launch-remote-access.sh /usr/bin/

# Script to fix the permissions / ownership which is called on container startup
# COPY files/tedge/fix-permissions.sh /usr/bin/
# Helper script to set the Cumulocity Basic Auth more easily
# COPY files/tedge/set-c8y-basic-auth.sh /usr/bin/


# Control which mappers are running
# You can see the list of thin-edge.io services and the related env variable
# in the service definition under:
# * https://github.com/thin-edge/tedge-services/tree/main/services/s6-overlay/s6-rc.d
ENV SERVICE_MOSQUITTO=1

ENV SERVICE_TEDGE_MAPPER_AWS=0
ENV SERVICE_TEDGE_MAPPER_AZ=0
ENV SERVICE_TEDGE_MAPPER_C8Y=1
ENV SERVICE_TEDGE_MAPPER_COLLECTD=0

ENV SERVICE_TEDGE_AGENT=1
ENV SERVICE_C8Y_FIRMWARE_PLUGIN=0
ENV SERVICE_TEDGE_CONTAINER_PLUGIN=0

# TODO: Create csr fails if the path nested path does not exist. It should create a nested path automatically
ENV TEDGE_DEVICE_CERT_PATH=/data/tedge-certificate.pem
ENV TEDGE_DEVICE_KEY_PATH=/data/tedge-private-key.pem

ENV TEDGE_MQTT_BRIDGE_BUILT_IN=true

USER root
