FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
COPY pom.xml .
COPY src ./src
RUN mvn -q -B package -DskipTests

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /src/target/buysell-api.jar app.jar
RUN useradd -r buysell && mkdir uploads && chown buysell uploads
USER buysell
EXPOSE 8080
ENTRYPOINT ["java","-jar","app.jar"]
