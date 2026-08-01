# Lesson 7 — Kubernetes (EKS) + ECR + Helm

Розгортання Django-застосунку (з lesson-4) на Amazon EKS у тій самій мережі
(VPC), що була створена в lesson-5, разом з ECR-репозиторієм для Docker-образу
та Helm-чартом для деплою.

## Структура проєкту

```
lesson-7/
│
├── main.tf                  # Головний файл для підключення модулів
├── backend.tf               # Налаштування бекенду для стейтів (S3 + DynamoDB)
├── variables.tf              # Змінні кореневого модуля
├── outputs.tf                # Загальні виводи ресурсів
│
├── modules/
│   ├── s3-backend/          # S3-бакет + DynamoDB для стейтів lesson-7
│   ├── vpc/                 # Data-source lookup існуючої VPC з lesson-5 (нічого не створює)
│   ├── ecr/                 # ECR-репозиторій для Docker-образу Django
│   └── eks/                 # EKS-кластер + managed node group + metrics-server
│
└── charts/
    └── django-app/
        ├── templates/
        │   ├── deployment.yaml
        │   ├── service.yaml
        │   ├── configmap.yaml
        │   └── hpa.yaml
        ├── Chart.yaml
        └── values.yaml
```

## Чому модуль `vpc` нічого не створює

Завдання вимагає розгорнути кластер "у тій самій мережі (VPC), яку ви
налаштували в попередньому домашньому завданні" (lesson-5). Тому модуль
`modules/vpc` **не створює нову VPC**, а знаходить вже існуючу через
`data "aws_vpc"` / `data "aws_subnets"` за тегом `Name = lesson-5-vpc`
(та тегами підмереж `lesson-5-vpc-public-*` / `lesson-5-vpc-private-*`,
які виставляє модуль `vpc` з lesson-5). Це означає, що перед `terraform apply`
в lesson-7 інфраструктура lesson-5 (VPC, підмережі) має вже існувати
(розгорнута і НЕ знищена через `terraform destroy`).

## 1. Bootstrap бекенду (перший запуск)

Аналогічно lesson-5 — `backend.tf` посилається на S3-бакет, який сам
створюється модулем `s3-backend`, тож перший запуск виконується без бекенду:

```bash
mv backend.tf backend.tf.disabled
terraform init
terraform apply
mv backend.tf.disabled backend.tf
terraform init -migrate-state
```

## 2. Створення кластера Kubernetes (EKS) та ECR

```bash
terraform plan
terraform apply
```

Це створить: S3/DynamoDB для стейту, ECR-репозиторій `django-app`,
EKS-кластер `lesson-7-eks` з managed node group (2–4 вузли, `t3.medium`)
у приватних підмережах lesson-5-vpc, а також addon `metrics-server`
(потрібен для роботи HPA).

## 3. Доступ до кластера через kubectl

```bash
aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks
kubectl get nodes
```

(Команда також виводиться в `terraform output configure_kubectl`.)

## 4. Збірка та завантаження Docker-образу Django до ECR

Образ Django береться з `lesson-4/app` (Dockerfile, `EXPOSE 8000`).

```bash
ECR_URL=$(terraform output -raw ecr_repository_url)

aws ecr get-login-password --region us-west-2 \
  | docker login --username AWS --password-stdin "$ECR_URL"

docker build -t django-app:latest ../lesson-4/app
docker tag django-app:latest "$ECR_URL:latest"
docker push "$ECR_URL:latest"
```

## 5. Деплой через Helm

Змінні середовища в `charts/django-app/values.yaml` (`env:`) перенесені з
`docker-compose.yml` / `settings.py` теми 4 (lesson-4): `POSTGRES_DB`,
`POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_HOST`, `POSTGRES_PORT`,
`DJANGO_DEBUG`, `DJANGO_SECRET_KEY`. Вони потрапляють у `ConfigMap` і
підключаються до контейнера через `envFrom.configMapRef`.

```bash
helm upgrade --install django-app charts/django-app \
  --set image.repository="$ECR_URL" \
  --set image.tag=latest

kubectl get pods
kubectl get svc django-app-django-app     # EXTERNAL-IP LoadBalancer
kubectl get hpa
```

Helm-чарт реалізує:
- **Deployment** — образ з ECR, env через `envFrom` → `ConfigMap`.
- **Service** — тип `LoadBalancer` для зовнішнього доступу (port 80 → 8000).
- **HPA** — `autoscaling/v2`, масштабування 2–6 подів при CPU > 70%.
- **ConfigMap** — змінні середовища з теми 4.

Перевірено локально: `terraform validate` (успішно) та `helm lint` /
`helm template` (успішно, рендер без помилок).

## Примітка щодо безпеки

`POSTGRES_PASSWORD` і `DJANGO_SECRET_KEY` перенесені в `ConfigMap` згідно з
вимогами завдання. У production-середовищі такі значення варто зберігати в
Kubernetes `Secret` (або AWS Secrets Manager / SSM Parameter Store), а не у
відкритому ConfigMap.

`POSTGRES_HOST=db` — це ім'я сервісу з `docker-compose.yml` (тема 4). У
реальному кластері це має вказувати на керовану БД (наприклад, Amazon RDS)
або на Kubernetes `Service` бази даних — це поза межами цього завдання, яке
вимагає лише перенести існуючі env-змінні в ConfigMap.

## Примітка щодо вартості

EKS-кластер, worker-вузли (EC2) та Load Balancer — платні ресурси AWS.
Рекомендується виконувати `terraform destroy` та `helm uninstall` одразу
після перевірки завдання.

```bash
helm uninstall django-app
terraform destroy
```
