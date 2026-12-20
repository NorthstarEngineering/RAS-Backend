# RAS Backend

Three independently buildable Go APIs share one PostgreSQL database. The repository is in development; no production deployment is configured.

## Services

| Service | Port | Health | Responsibilities |
|---|---:|---|---|
| Auth API | 9001 | `GET /health` | Authentication, users, refresh tokens |
| Branch API | 9002 | `GET /health` | Branch records and settings |
| Attendance API | 9003 | `GET /health` | Employees, attendance, deductions, overtime |

The source audit and scope gaps are in [docs/audit.md](docs/audit.md). See [architecture](docs/architecture.md), [API reference](docs/api.md), [database workflow](docs/database.md), [development](docs/development.md), [security](docs/security.md), and [deployment](docs/deployment.md).

## Local start

Install Go 1.27.2, Docker Desktop with Compose v2, Git, and optionally GNU Make. Copy `.env.example` to `.env` only if `.env` does not already exist, then set unique local passwords and a random JWT secret.

```powershell
docker compose -f deploy/docker-compose.yml up --build -d
docker compose -f deploy/docker-compose.yml ps
docker compose -f deploy/docker-compose.yml logs -f --tail=100
docker compose -f deploy/docker-compose.yml down
```

Normal shutdown retains PostgreSQL data in its named volume. To deliberately erase only the disposable local volume and replay schema, set `APP_ENV=development` and run `make db-reset-local`; this deletes all data in that local volume. See [database reset and migration details](docs/database.md).

## Checks

Run `make check vet test build`. Run `make integration` with the Compose database available. Central Goose migrations are under `database/migrations/`; apply them with `make db-up`. Do not have APIs apply schema at startup.

## Git and AWS boundaries

The original three Git histories are preserved locally under `.git-preservation/` and excluded from this repository. The monorepo uses the `NorthstarEngineering/RAS-Backend` GitHub repository. Changes are organized as stacked feature branches and should be merged through pull requests in dependency order. AWS development infrastructure has been applied previously. The 2026-12-11 termination workflow failed during Terraform destroy because the GitHub Terraform role lacked several delete permissions; the AWS stack may therefore be partially destroyed. Treat the current AWS resource state and API endpoint as unverified until a fresh Terraform plan and successful post-destroy checks complete. Do not assume the stack is fully gone or fully running.

## AWS administrative shell

The development application EC2 instance is an administrative shell for the
private RDS database. Terraform gives its IAM role SSM access to the encrypted
database-password parameter, and the application security group is already
allowed to connect to RDS on port 5432.

For the eu-west-3 deployment, Terraform authorizes the AWS EC2 Instance
Connect range `35.180.112.80/29` on port 22. The development tfvars example
selects the existing `depi-task` EC2 key pair. Keep its private `.pem` file
only on the authorized laptop (for this workspace it is expected at
`C:\Users\myfin\.ssh\depi-task.pem`); never commit, upload, or place it
in GitHub Actions artifacts. Direct SSH additionally requires setting
`ssh_allowed_cidr` to the laptop current public IPv4 `/32`; otherwise use SSM
or EC2 Instance Connect. Session Manager remains available through the
instance profile.

After connecting to the instance, run:

```bash
/usr/local/bin/ras-db-shell.sh
```

Examples:

```bash
/usr/local/bin/ras-db-shell.sh -c 'SELECT COUNT(*) FROM employees;'
/usr/local/bin/ras-db-shell.sh -c '\dt'
```

The RDS instance has deletion protection enabled by default, so replacing the
EC2 instance does not delete the database or its data. To replace only the
shell instance:

```bash
terraform -chdir=infra/terraform/dev destroy \
  -target=module.application.aws_instance.this -auto-approve
terraform -chdir=infra/terraform/dev apply
```

Do not run a full infrastructure destroy when the database must be retained.
