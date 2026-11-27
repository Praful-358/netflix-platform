FROM jenkins/jenkins:lts-jdk17
USER root
# docker CLI talks to the host daemon through the mounted socket; the awscli uses the EC2 instance role.
RUN apt-get update \
 && apt-get install -y --no-install-recommends docker.io awscli jq git curl \
 && rm -rf /var/lib/apt/lists/*
USER jenkins
RUN jenkins-plugin-cli --plugins \
    workflow-aggregator git github credentials-binding timestamper ws-cleanup \
    pipeline-stage-view email-ext sonar htmlpublisher
