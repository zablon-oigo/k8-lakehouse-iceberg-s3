# Stage 1: build jar
FROM eclipse-temurin:17-jdk AS build
WORKDIR /app
RUN apt-get update && apt-get install -y maven && rm -rf /var/lib/apt/lists/*
COPY app .
RUN mvn clean package -DskipTests 

