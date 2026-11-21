# =====================================================================
# Dockerfile do backend — build em duas fases (multi-stage).
#
# Fase 1 (build): imagem com JDK + Maven compila e empacota o jar.
# Fase 2 (runtime): imagem só com o JRE (mais pequena e com menos superfície
#   de ataque), onde copiamos o jar já separado em "camadas".
#
# Porquê camadas? As dependências (~95% do tamanho) quase nunca mudam; o
# nosso código muda sempre. Com camadas separadas, o Docker reutiliza a
# camada das dependências e cada build/push novo só envia alguns KB.
#
#   docker build -t languify-backend .
#   docker run -p 8080:8080 --env-file .env languify-backend
# =====================================================================

# ---------- Fase 1: build ----------
FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace

# Primeiro só o que define as dependências → esta camada fica em cache
# enquanto o pom.xml não mudar.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN chmod +x mvnw && ./mvnw -B -q dependency:go-offline

# Depois o código.
COPY src/ src/
RUN ./mvnw -B -q package -DskipTests \
 && java -Djarmode=tools -jar target/languify-backend-*.jar extract --layers --launcher --destination target/extracted

# ---------- Fase 2: runtime ----------
FROM eclipse-temurin:21-jre

# Nunca correr como root dentro do container.
RUN groupadd --system languify && useradd --system --gid languify --no-create-home languify
WORKDIR /app

COPY --from=build /workspace/target/extracted/dependencies/ ./
COPY --from=build /workspace/target/extracted/spring-boot-loader/ ./
COPY --from=build /workspace/target/extracted/snapshot-dependencies/ ./
COPY --from=build /workspace/target/extracted/application/ ./

USER languify
EXPOSE 8080 8081

# Usa até 75% da memória do container para a heap (em vez de um valor fixo).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError"

ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]
