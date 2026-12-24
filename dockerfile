# Stage 1: Build the application using the SDK image
FROM mcr.microsoft.com/dotnet/sdk:11.0 AS build
WORKDIR /src

# Copy the project file and restore dependencies first (optimizes layer caching)
COPY ["src/CloudForge.Api/CloudForge.Api.csproj", "./"]
RUN dotnet restore "CloudForge.Api.csproj"

# Copy the rest of the source code and publish the release build
COPY src/CloudForge.Api/ ./
RUN dotnet publish "CloudForge.Api.csproj" -c Release -o /app/publish /p:UseAppHost=false

# Create the final runtime image using the ASP.NET Runtime image
FROM mcr.microsoft.com/dotnet/aspnet:11.0 AS final

# Create a non-root group and user with explicit IDs
RUN groupadd --gid 10001 appgroup && \
    useradd --uid 10001 --gid appgroup --no-create-home --shell /usr/sbin/nologin appuser

WORKDIR /app
EXPOSE 8080

# Copy only the compiled output from the "build" stage
COPY --chown=0:10001 --from=build /app/publish .

# Lock down permissions for the application directory to ensure proper access control
RUN chown root:10001 /app && \
    find /app -type d -exec chmod 750 {} + && \
    find /app -type f -exec chmod 640 {} +

# standard non-root user for running the application
USER 10001:10001

# Start the API
ENTRYPOINT ["dotnet", "CloudForge.Api.dll"]
