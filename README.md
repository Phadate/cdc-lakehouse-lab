# CDC Lakehouse Lab

A hands-on lab for exploring change data capture (CDC) pipelines and lakehouse-style analytics.

## Overview

This project demonstrates how database changes can be captured, moved, stored, and queried through a lakehouse architecture. Use it as a local learning environment for designing reliable data pipelines and experimenting with incremental data ingestion.

## Prerequisites

- Git
- Docker and Docker Compose
- [Project-specific runtime or CLI tools](#setup)

## Setup

1. Clone the repository:

   ```bash
   git clone <repository-url>
   cd cdc-lakehouse-lab
   ```

2. Start the lab services:

   ```bash
   docker compose up -d
   ```

3. Follow the exercises below and verify that all services are healthy:

   ```bash
   docker compose ps
   ```

## Exercises

1. Create a source table and insert sample records.
2. Update and delete records to generate CDC events.
3. Capture changes in the ingestion pipeline.
4. Store the resulting events and table snapshots in the lakehouse.
5. Query the current state and historical changes.

## Project Structure

```text
.
├── README.md
├── docker-compose.yml
└── ...
```

Adjust this section to match the repository's actual components.

## Configuration

Copy the sample environment file and update credentials or endpoints if needed:

```bash
cp .env.example .env
```

Do not commit secrets or credentials to source control.

## Useful Commands

```bash
docker compose logs -f       # View service logs
docker compose ps            # Check service status
docker compose down          # Stop the lab
docker compose down -v       # Stop the lab and remove volumes
```

## Cleanup

```bash
docker compose down -v
```

## Troubleshooting

- **A service is unavailable:** Check `docker compose ps` and inspect logs with `docker compose logs <service-name>`.
- **Changes are not appearing:** Confirm that CDC is enabled for the source database and that the ingestion connector is running.
- **Port conflicts:** Stop the conflicting process or update the published ports in `docker-compose.yml`.

## License

Add the project's license and copyright information here.
