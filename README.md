# goit-devops

Terraform + Helm проєкт: VPC, ECR, EKS, **RDS/Aurora**, Jenkins, Argo CD та Django-застосунок.

## Структура

```
.
├── main.tf / backend.tf / variables.tf / outputs.tf
├── app/                      # Django (Dockerfile, Jenkinsfile, settings.py)
├── charts/django-app/        # Helm chart застосунку (deployment, service, configmap, secret, hpa)
└── modules/
    ├── s3-backend/  vpc/  ecr/  eks/
    ├── rds/                  # універсальний модуль: Aurora або RDS (use_aurora)
    ├── jenkins/
    └── argo_cd/              # + charts/ (App-of-Apps)
```

Опис CI/CD (Jenkins -> ECR -> Argo CD) — у [README.lesson-8-9.md](README.lesson-8-9.md),
опис модуля БД — у [modules/rds/README.md](modules/rds/README.md).

## Запуск

```bash
cp terraform.tfvars.example terraform.tfvars   # задайте rds_password
terraform init
terraform apply -var="git_repo_url=https://github.com/Yulia739/goit-devops.git"
```

Тип БД перемикається однією змінною: `-var="use_aurora=true"`.
Endpoint БД (`module.rds.host`) автоматично потрапляє в Django: Argo CD Application
передає його в чарт `django-app` як `env.POSTGRES_HOST`, а пароль зберігається в Secret.

## Порядок запуску та видалення інфраструктури

Проєкт використовує віддалений backend (`modules/s3-backend`) — S3-бакет і DynamoDB-таблицю
для зберігання та блокування Terraform state. Оскільки всі інші модулі (rds, vpc, eks, ecr,
jenkins, argo_cd тощо) залежать від цього backend, **порядок apply/destroy має значення**.

### Підняття інфраструктури (apply)

1. Спочатку розгорнути `s3-backend` (S3-бакет + DynamoDB-таблиця для state).
2. Налаштувати backend у `backend.tf` на щойно створені бакет і таблицю.
3. Лише після цього виконувати `terraform apply` для решти модулів (vpc, ecr, eks, rds, jenkins, argo_cd тощо).

### Видалення інфраструктури (destroy)

⚠️ **Ніколи не видаляйте весь проєкт одним `terraform destroy` з кореня**, якщо backend
(S3 + DynamoDB) описаний у тому ж стейті — Terraform може видалити бакет/таблицю ще до того,
як завершить видалення інших ресурсів, і state стане недоступним.

Правильний порядок:

1. Спочатку `terraform destroy` для всіх модулів, що **використовують** backend
   (rds, eks, vpc, ecr, jenkins, argo_cd тощо) — тобто основної інфраструктури.
2. Після цього — окремо видалити `s3-backend` (S3-бакет + DynamoDB-таблицю),
   і лише якщо він дійсно більше не потрібен.
3. Щоб уникнути непередбачуваних рахунків AWS, обов'язково видаляйте створені під час
   перевірки ресурси командою `terraform destroy` одразу після завершення тестування.

Підняття інфраструктури після повного видалення виконується у зворотному порядку:
спочатку `s3-backend`, потім усе інше — без бакета/таблиці немає куди писати state.
