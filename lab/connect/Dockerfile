# Stage 1: download the JDBC connector from Confluent Hub
FROM alpine:3.20 AS fetch
ARG JDBC_VERSION=10.8.2
RUN apk add --no-cache curl unzip
RUN curl -fsSL -o /tmp/jdbc.zip \
      "https://hub-downloads.confluent.io/api/plugins/confluentinc/kafka-connect-jdbc/versions/${JDBC_VERSION}/confluentinc-kafka-connect-jdbc-${JDBC_VERSION}.zip" \
 && unzip -q /tmp/jdbc.zip -d /tmp/plugin

# Stage 2: the same Debezium Connect you already run, plus the plugin
FROM quay.io/debezium/connect:3.0
COPY --from=fetch /tmp/plugin/ /kafka/connect/
