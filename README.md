# goit-devops
Homework

## Lesson 4 — Dockerized Django + PostgreSQL + Nginx

Project structure:

- `app/` — Django project (`config` project, `core` app) and its `Dockerfile`
- `nginx/nginx.conf` — Nginx reverse proxy configuration
- `docker-compose.yml` — orchestrates the `web` (Django), `db` (PostgreSQL) and `nginx` services

### Run locally

```bash
docker-compose up -d
```

Then open [http://localhost](http://localhost) in a browser. The page renders the PostgreSQL
server version, confirming that Django is connected to the database through Nginx.

To stop the stack:

```bash
docker-compose down
```
