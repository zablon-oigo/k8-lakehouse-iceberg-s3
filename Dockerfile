# Stage 1: Build application
FROM maven:3.9-eclipse-temurin-17 AS build

WORKDIR /app

COPY app/pom.xml .
COPY app/src ./src

RUN mvn clean package -DskipTests


# Stage 2: Download Spark dependencies
FROM maven:3.9-eclipse-temurin-17 AS dependencies

WORKDIR /deps

RUN mvn dependency:get \
    -Dartifact=org.apache.iceberg:iceberg-spark-runtime-3.5_2.12:1.6.1 && \
    mvn dependency:get \
    -Dartifact=org.apache.iceberg:iceberg-aws-bundle:1.6.1 && \
    mvn dependency:get \
    -Dartifact=org.projectnessie.nessie-integrations:nessie-spark-extensions-3.5_2.12:0.99.0 && \
    mvn dependency:get \
    -Dartifact=org.postgresql:postgresql:42.7.4

# Stage 3: Spark runtime
FROM apache/spark:3.5.3-scala2.12-java17-ubuntu

USER root

COPY --from=build /app/target/lakehouse.jar /opt/spark/jars/

COPY --from=dependencies /root/.m2/repository/org/apache/iceberg/iceberg-spark-runtime-3.5_2.12/1.6.1/*.jar /opt/spark/jars/

COPY --from=dependencies /root/.m2/repository/org/apache/iceberg/iceberg-aws-bundle/1.6.1/*.jar /opt/spark/jars/

COPY --from=dependencies /root/.m2/repository/org/projectnessie/nessie-integrations/nessie-spark-extensions-3.5_2.12/0.99.0/*.jar /opt/spark/jars/

COPY --from=dependencies /root/.m2/repository/org/postgresql/postgresql/42.7.4/*.jar /opt/spark/jars/

USER spark