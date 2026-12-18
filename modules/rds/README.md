# Модуль `rds`

Універсальний Terraform-модуль для розгортання бази даних в AWS.
Залежно від значення змінної `use_aurora` модуль створює:

- **Aurora Cluster** (`aws_rds_cluster` + один або декілька `aws_rds_cluster_instance`), якщо `use_aurora = true`;
- **звичайну RDS instance** (`aws_db_instance`), якщо `use_aurora = false`.

В обох випадках модуль автоматично створює:

- `aws_db_subnet_group` — DB Subnet Group на основі переданих підмереж;
- `aws_security_group` (+ правила ingress/egress) — окрема security group для бази даних;
- Parameter Group з базовими параметрами `max_connections`, `log_statement`, `work_mem`
  (`aws_db_parameter_group` для звичайної RDS, `aws_rds_cluster_parameter_group` для Aurora).

## Структура модуля

```
modules/rds/
├── rds.tf         # aws_db_instance (використовується, якщо use_aurora = false)
├── aurora.tf      # aws_rds_cluster + aws_rds_cluster_instance (use_aurora = true)
├── shared.tf      # subnet group, security group, parameter groups
├── variables.tf   # вхідні змінні модуля
├── outputs.tf     # виводи модуля
├── versions.tf    # версії terraform та провайдера aws
└── README.md
```

## Приклад використання

### Звичайна RDS instance (PostgreSQL)

```hcl
module "rds" {
  source = "./modules/rds"

  use_aurora = false
  identifier = "myapp-dev-db"

  engine         = "postgres"
  engine_version = "15.4"
  family         = "postgres15"
  instance_class = "db.t3.medium"
  multi_az       = false

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [module.eks.node_security_group_id]

  db_name  = "myapp"
  username = "myapp_admin"
  password = var.db_password

  max_connections = "200"
  log_statement   = "ddl"
  work_mem        = "8192"

  tags = {
    Environment = "dev"
    Project     = "myapp"
  }
}
```

### Aurora Cluster (PostgreSQL-сумісний)

```hcl
module "rds" {
  source = "./modules/rds"

  use_aurora             = true
  identifier              = "myapp-prod-db"
  aurora_instance_count   = 2 # writer + 1 reader

  engine         = "aurora-postgresql"
  engine_version = "15.4"
  family         = "aurora-postgresql15"
  instance_class = "db.r6g.large"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [module.eks.node_security_group_id]

  db_name  = "myapp"
  username = "myapp_admin"
  password = var.db_password

  tags = {
    Environment = "prod"
    Project     = "myapp"
  }
}
```

## Як змінити тип БД / engine / клас інстансу

- **Тип БД (Aurora чи звичайна RDS)** — перемикається однією змінною `use_aurora`
  (`true` → Aurora Cluster, `false` → `aws_db_instance`). Решта змінних (engine,
  engine_version, instance_class, subnet_ids, security group і т.д.) не потребують змін.
- **Engine** — змінна `engine`. Для звичайної RDS: `postgres`, `mysql`, `mariadb` тощо.
  Для Aurora: `aurora-postgresql` або `aurora-mysql`.
- **Версія engine** — змінна `engine_version`.
- **Клас інстансу** — змінна `instance_class` (наприклад `db.t3.medium`, `db.r6g.large`).
- **Родина parameter group** — змінна `family` **повинна відповідати** обраним `engine` +
  `engine_version` (наприклад `postgres15` для звичайної RDS або `aurora-postgresql15`
  для Aurora), інакше AWS поверне помилку при створенні parameter group.
- **Multi-AZ** — змінна `multi_az` (діє тільки для звичайної RDS, для Aurora
  відмовостійкість забезпечується кількістю інстансів через `aurora_instance_count`).
- **Кількість інстансів Aurora** — змінна `aurora_instance_count` (1 = лише writer,
  2+ = writer + reader-и).

## Вхідні змінні

| Змінна | Тип | За замовчуванням | Опис |
|---|---|---|---|
| `use_aurora` | `bool` | `false` | `true` → Aurora Cluster, `false` → звичайна RDS instance |
| `identifier` | `string` | — | Базовий ідентифікатор для всіх ресурсів |
| `engine` | `string` | `"postgres"` | Engine БД (`postgres`, `mysql`, `aurora-postgresql`, `aurora-mysql` і т.д.) |
| `engine_version` | `string` | `"15.4"` | Версія engine |
| `family` | `string` | `"postgres15"` | Родина parameter group, відповідна engine + engine_version |
| `instance_class` | `string` | `"db.t3.medium"` | Клас інстансу БД |
| `multi_az` | `bool` | `false` | Multi-AZ для звичайної RDS (ігнорується для Aurora) |
| `aurora_instance_count` | `number` | `1` | Кількість інстансів в Aurora кластері (тільки для `use_aurora = true`) |
| `vpc_id` | `string` | — | ID VPC для security group та subnet group |
| `subnet_ids` | `list(string)` | — | Підмережі для DB Subnet Group |
| `allowed_cidr_blocks` | `list(string)` | `[]` | CIDR-блоки, яким дозволено доступ до БД |
| `allowed_security_group_ids` | `list(string)` | `[]` | Security groups, яким дозволено доступ до БД |
| `port` | `number` | `5432` | Порт БД |
| `db_name` | `string` | — | Назва бази даних, що створюється при ініціалізації |
| `username` | `string` | — | Master-користувач (sensitive) |
| `password` | `string` | — | Пароль master-користувача (sensitive) |
| `allocated_storage` | `number` | `20` | Розмір диска у GiB (тільки для звичайної RDS) |
| `storage_type` | `string` | `"gp3"` | Тип диска (тільки для звичайної RDS) |
| `backup_retention_period` | `number` | `7` | Днів зберігання бекапів |
| `publicly_accessible` | `bool` | `false` | Публічна доступність БД |
| `skip_final_snapshot` | `bool` | `true` | Пропускати фінальний снапшот при видаленні |
| `storage_encrypted` | `bool` | `true` | Шифрування сховища |
| `deletion_protection` | `bool` | `false` | Захист від видалення |
| `max_connections` | `string` | `"100"` | Параметр `max_connections` для parameter group |
| `log_statement` | `string` | `"none"` | Параметр `log_statement` для parameter group |
| `work_mem` | `string` | `"4096"` | Параметр `work_mem` (КБ) для parameter group |
| `tags` | `map(string)` | `{}` | Теги для всіх ресурсів модуля |

## Виводи

| Вивід | Опис |
|---|---|
| `endpoint` | Endpoint для підключення (writer endpoint для Aurora, endpoint для RDS) |
| `reader_endpoint` | Reader endpoint Aurora (null для звичайної RDS) |
| `host` | Hostname БД без порту (writer endpoint для Aurora) — підставляється в `POSTGRES_HOST` Django |
| `db_name` | Назва БД — підставляється в `POSTGRES_DB` |
| `port` | Порт БД |
| `db_subnet_group_name` | Назва DB Subnet Group |
| `security_group_id` | ID security group бази даних |
| `parameter_group_name` | Назва parameter group |
| `arn` | ARN створеної БД (кластера або instance) |
| `identifier` | Ідентифікатор створеної БД |

## Підключення до Django (settings.py + Helm chart)

Виводи модуля використовуються в кореневому `main.tf`, щоб застосунок з lesson-4
працював із цією БД без ручних змін:

```
module.rds.host / port / db_name ─► module "argo_cd" (db_host, db_port, db_name, ...)
        │
        ├─► Application Argo CD (helm parameters): env.POSTGRES_HOST, env.POSTGRES_PORT,
        │       env.POSTGRES_DB, env.POSTGRES_USER, env.POSTGRES_SSLMODE=require
        └─► Kubernetes Secret `django-app-db`: POSTGRES_PASSWORD, DJANGO_SECRET_KEY
                  ▲ chart django-app: secret.existingSecret = django-app-db
```

- `app/config/settings.py` читає `POSTGRES_DB/USER/PASSWORD/HOST/PORT/SSLMODE` із середовища,
  тому окремих змін коду для RDS/Aurora не потрібно (`sslmode=require` обов'язковий для PostgreSQL 15+).
- Пароль не потрапляє в Git: Terraform кладе його в Secret, чарт підключає його через `secretRef`.
- Якщо `db_host` порожній, чарт працює з локальною БД зі `values.yaml` (локальний кластер).
