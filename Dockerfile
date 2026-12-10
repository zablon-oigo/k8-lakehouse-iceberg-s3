# Stage 1: build jar
FROM eclipse-temurin:17-jdk AS build
WORKDIR /app
RUN apt-get update && apt-get install -y maven && rm -rf /var/lib/apt/lists/*
COPY app .
RUN mvn clean package -DskipTests 

# Stage 2: runtime image with Spark
FROM apache/spark:3.5.3-scala2.12-java17-ubuntu
USER root
COPY --from=build /app/target/lakehouse.jar /opt/spark/jars/lakehouse.jar
USER spark
