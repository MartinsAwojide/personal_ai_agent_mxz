# Summary of Recent Project Updates

This document summarizes the recent changes made to the Personal AI Agent project, including a major backend refactoring, the removal of the Docker dependency for the database, and several documentation improvements.

## Backend Refactoring

The backend has undergone a significant refactoring to improve its structure and scalability. The key changes include:

*   **New Directory Structure:** The API endpoints have been moved from a single `v1` module to a more organized `routers` directory. This improves code organization and makes it easier to find and maintain specific endpoints.
*   **New Models and Repositories:** Several new database models and repositories have been added to support new features, including:
    *   `chat_history`: For storing chat history.
    *   `session`: For managing user sessions.
    *   `task`: For tracking tasks.

## External Database

The project has been updated to remove the dependency on Docker for running the database. The `start_project.sh` and `build_and_serve.sh` scripts have been modified to support an external PostgreSQL database. You will now need to configure your own database and provide the connection details in the `backend/.env` file.

## Frontend Serving

The backend has been updated with a more robust method for serving the Next.js frontend. A new catch-all route has been added to `backend/app/main.py` that intelligently serves static files or the main `index.html` for single-page application (SPA) navigation. This ensures that all frontend routes are correctly handled by the client-side router.

## Documentation Updates

Several documentation files have been updated to reflect the recent changes:

*   **`README.md`:** The main `README.md` file has been updated with the new manual and automated setup instructions.
*   **`backend/README.md` and `frontend/README.md`:** The README files for the backend and frontend have been updated with standalone instructions for development.
*   **`project-docs/mcp-updates-summary.md`:** A new document has been added that provides a canonical list of tools available across all MCP servers.
*   **`project-docs/recent-updates-summary.md`:** This document provides a high-level summary of all the recent changes to the project.

## GCP / Terraform production

*   **`terraform/gcp`:** Terraform module provisions **VPC**, **VPC access connector**, **Cloud SQL (PostgreSQL, private IP)**, **Memorystore Redis**, **Secret Manager** secrets and IAM, **Artifact Registry**, Docker **build+push** from the repo root **Dockerfile**, and **Cloud Run (gen2)** with application env vars wired to Cloud SQL, Redis, OpenRouter, and OAuth-related secrets.
*   **`project-docs/deployment/gcp-cloud-run.md`:** Slide-oriented runbook (architecture diagram, local vs prod table, outputs, cost framing) aligned with Terraform and `backend/app/config.py`.
*   **`project-docs/development-progress/`** (overview, tech-stack, engineering-design, api_documentation): Updated so **GCP** is the documented production path (replacing older AWS/Vercel-style narratives where applicable); production URL is described via **`terraform output -raw cloud_run_url`**, not placeholder product domains.
