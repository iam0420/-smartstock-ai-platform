# syntax=docker/dockerfile:1
# Multi-stage build for optimized image

FROM eclipse-temurin:21-jdk AS builder

WORKDIR /app

# Copy Gradle wrapper and build files
COPY gradle/ gradle/
COPY gradlew build.gradle settings.gradle ./

# Copy or create gradle.properties with timeout settings
COPY gradle.properties* ./

# Make gradlew executable
RUN chmod +x gradlew

# Initialize Gradle wrapper (this downloads Gradle if needed)
# Using cache mount to speed up subsequent builds
RUN --mount=type=cache,target=/root/.gradle \
    ./gradlew --version || echo "Gradle wrapper initialized"

# Download dependencies first (cached layer)
# This layer will be cached unless build.gradle changes
RUN --mount=type=cache,target=/root/.gradle \
    ./gradlew dependencies --no-daemon --refresh-dependencies || true

# Copy source code
COPY src/ src/

# Build the application (skip tests for faster builds)
RUN --mount=type=cache,target=/root/.gradle \
    ./gradlew bootJar -x test --no-daemon --stacktrace

# Verify JAR was created
RUN ls -lah /app/build/libs/ && \
    test -f /app/build/libs/smartstock-api.jar || \
    (echo "ERROR: JAR file not found!" && exit 1)

# ============================================================
# Runtime image
# ============================================================
FROM eclipse-temurin:21-jre-alpine

# Create non-root user
RUN addgroup -S spring && adduser -S spring -G spring

WORKDIR /app

# Copy built JAR from builder stage
COPY --from=builder /app/build/libs/smartstock-api.jar app.jar

# Change ownership to spring user
RUN chown spring:spring app.jar

# Switch to non-root user
USER spring:spring

EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --retries=3 \
    CMD wget -qO- http://localhost:8080/api/actuator/health || exit 1

# Optimized JVM settings for containerized environment
ENTRYPOINT ["java", \
    "-XX:+UseZGC", \
    "-XX:MaxRAMPercentage=75.0", \
    "-XX:+UseStringDeduplication", \
    "-XX:+OptimizeStringConcat", \
    "-Djava.security.egd=file:/dev/./urandom", \
    "-Dspring.backgroundpreinitializer.ignore=true", \
    "-jar", "app.jar"]