# What the Connect IQ simulator needs to run without a screen. It links against
# libwebkit2gtk-4.0, which Ubuntu dropped after 22.04: hence a container rather
# than the CI runner itself. Garmin's SDK, device profiles and fonts are never
# copied in the image, they are mounted when it runs.
FROM ubuntu:22.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libsm6 \
        libusb-1.0-0 \
        libwebkit2gtk-4.0-37 \
        openjdk-17-jre-headless \
        xvfb \
    && rm -rf /var/lib/apt/lists/*
