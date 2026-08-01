# Lesson 5 — Terraform AWS Infrastructure

Terraform-структура для базової AWS-інфраструктури: бекенд стейтів у S3 з блокуванням через DynamoDB, мережа (VPC) з публічними та приватними підмережами, та ECR-репозиторій для Docker-образів.

## Структура проєкту

```
lesson-5/
│
├── main.tf                  # Підключення модулів
├── backend.tf                # Налаштування бекенду для стейтів (S3 + DynamoDB)
├── variables.tf              # Змінні кореневого модуля
├── outputs.tf                # Загальне виведення ресурсів
│
├── modules/
│   ├── s3-backend/           # S3-бакет для стейтів + DynamoDB для блокування
│   │   ├── s3.tf
│   │   ├── dynamodb.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── vpc/                  # VPC, підмережі, IGW, NAT, маршрутизація
│   │   ├── vpc.tf
│   │   ├── routes.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   └── ecr/                  # ECR-репозиторій
│       ├── ecr.tf
│       ├── variables.tf
│       └── outputs.tf
│
└── README.md
```

## Модулі

### s3-backend
Створює S3-бакет для зберігання Terraform state (з увімкненим версіюванням, шифруванням AES256 та заблокованим публічним доступом) і DynamoDB-таблицю (`LockID` як hash key, `PAY_PER_REQUEST`) для блокування стейту під час паралельних запусків.

### vpc
Створює VPC із заданим CIDR-блоком, 3 публічні та 3 приватні підмережі в різних зонах доступності, Internet Gateway для публічних підмереж, один NAT Gateway (в першій публічній підмережі, спільний для всіх приватних підмереж — для економії коштів під час навчання) та Route Tables з відповідною маршрутизацією.

### ecr
Створює ECR-репозиторій з увімкненим автоматичним скануванням образів при push (`scan_on_push`) та repository policy, що дозволяє push/pull образів обліковому запису AWS-акаунту.

## Bootstrap (важливо!)

`backend.tf` посилається на S3-бакет, який сам створюється модулем `s3-backend`. Через це "яйце і курка" перший `terraform init` не може одразу використати S3-бекенд — бакета ще не існує.

Порядок першого запуску:

1. Тимчасово вимкнути S3-бекенд (перейменувати `backend.tf` → `backend.tf.disabled`, або закоментувати блок `backend "s3"`).
2. Виконати `terraform init`, `terraform plan`, `terraform apply` — стейт зберігається локально, створюються S3-бакет, DynamoDB, VPC, ECR.
3. Повернути `backend.tf` (перейменувати назад / розкоментувати).
4. Виконати `terraform init -migrate-state` — Terraform перенесе локальний стейт у щойно створений S3-бакет.
5. Усі наступні запуски (`terraform plan`, `terraform apply`) вже працюють через S3-бекенд з блокуванням через DynamoDB.

## Команди

```bash
terraform init
terraform plan
terraform apply
terraform destroy
```

## Змінні (значення за замовчуванням, задані в `main.tf`)

| Змінна | Значення |
|---|---|
| `bucket_name` | `yulia-lesson5-tfstate-678780124631` |
| `vpc_cidr_block` | `10.0.0.0/16` |
| `public_subnets` | `10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24` |
| `private_subnets` | `10.0.4.0/24, 10.0.5.0/24, 10.0.6.0/24` |
| `availability_zones` | `us-west-2a, us-west-2b, us-west-2c` |
| `ecr_name` | `lesson-5-ecr` |

## Примітка щодо вартості

NAT Gateway та Elastic IP є платними ресурсами AWS (тарифікація за годину роботи + трафік). Рекомендується виконувати `terraform destroy` одразу після перевірки завдання, щоб уникнути зайвих витрат.
