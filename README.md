# goit-devops — фінальний проєкт

AWS-інфраструктура на Terraform для Django-застосунку з повним CI/CD: EKS, RDS, ECR, Jenkins (CI),
Argo CD (CD/GitOps), Prometheus + Grafana (моніторинг та автомасштабування).

## Архітектура

```
                         ┌────────────────────────────────────────────┐
                         │                    VPC                     │
                         │   3 public + 3 private subnet (3 AZ), NAT  │
                         │  ┌────────────────────────────────────┐   │
                         │  │              EKS cluster            │   │
   Jenkins (CI) ─push──▶ ECR │  jenkins ns   argocd ns  monitoring ns │
   Kaniko, IRSA           │  │  django-app ns (Deployment+HPA+probes) │◀──▶ RDS PostgreSQL
   git push tag ──▶ Git ──┼─▶│  Argo CD стежить за charts/django-app  │    (private subnet,
   (values.yaml)          │  └────────────────────────────────────┘   │     SG: тільки з EKS)
                         └────────────────────────────────────────────┘
```

Потік деплою: розробник пушить код → Jenkins (Kaniko, без Docker-in-Docker) збирає образ і пушить його в
ECR → Jenkins оновлює `charts/django-app/values.yaml` (тег образу) і пушить коміт з `[skip ci]` →
Argo CD помічає зміну в Git і автоматично синхронізує `Deployment` у кластері (`automated.prune` +
`selfHeal`). HPA масштабує under-workload за CPU (2–6 реплік), Prometheus/Grafana показують метрики
кластера й подів.

## Структура проєкту

```
main.tf, backend.tf, outputs.tf, variables.tf   # кореневий wiring, усі значення - через var.*
modules/
  s3-backend/   S3 (versioning, SSE, lifecycle) + DynamoDB lock table
  vpc/          VPC, 3 public + 3 private subnet, IGW, 1 NAT Gateway, ELB-теги для автодискавері
  ecr/          ECR repo + repository policy + lifecycle policy
  eks/          EKS cluster + managed node group + OIDC (IRSA) + EBS CSI driver + gp3 StorageClass
  rds/          Універсальний RDS/Aurora модуль (шифрування, приватна мережа, SG-scoped ingress)
  jenkins/      Helm-реліз Jenkins (Kaniko-агент, IRSA, JCasC)
  argo_cd/      Helm-реліз Argo CD + локальний App-of-Apps чарт (charts/)
  monitoring/   Helm-реліз kube-prometheus-stack (Prometheus + Grafana + Alertmanager)
charts/django-app/   Helm-чарт застосунку (Deployment+probes, Service, ConfigMap, HPA) - GitOps-джерело
Django/              Django-застосунок, Dockerfile, docker-compose.yaml (лок. розробка), Jenkinsfile
```

## Передумови

- Terraform >= 1.5, AWS CLI з налаштованими креденшелами, kubectl, helm.
- AWS-акаунт з правами на створення VPC/EKS/RDS/ECR/IAM/S3/DynamoDB.

## Bootstrap (перший запуск - S3-бекенд ще не існує)

Backend-блок в `backend.tf` не може посилатись на змінні, тож бакет/таблиця повинні існувати ще до
`terraform init` з увімкненим S3-бекендом:

```bash
mv backend.tf backend.tf.disabled
terraform init                              # локальний стейт
terraform apply -target=module.s3_backend   # створює S3-бакет + DynamoDB
mv backend.tf.disabled backend.tf
terraform init -migrate-state -force-copy   # переносить локальний стейт у щойно створений S3-бекенд
```

## Розгортання

```bash
terraform plan -out=tfplan
terraform apply "tfplan"
```

Після завершення (EKS + node group + Helm-релізи Jenkins/Argo CD/monitoring - зазвичай 20–30 хв):

```bash
eval $(terraform output -raw configure_kubectl)

kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
kubectl get all -n django-app
```

### Доступ до сервісів

```bash
kubectl port-forward svc/jenkins 8080:8080 -n jenkins        # http://localhost:8080, admin / terraform output -raw jenkins_admin_password
kubectl port-forward svc/argocd-server 8081:80 -n argocd     # http://localhost:8081, admin / terraform output -raw argocd_admin_password
kubectl port-forward svc/grafana 3000:80 -n monitoring       # http://localhost:3000, admin / terraform output -raw grafana_admin_password
```

Argo CD-сервер навмисно працює в `--insecure` режимі (`configs.params.server.insecure: true` в
`modules/argo_cd/values.yaml`) - простіше для локального доступу без керування TLS-сертифікатами,
тому port-forward іде на порт `80` (HTTP), а не `443`.

Паролі не зберігаються у Git - вони генеруються `random_password` у Terraform і читаються так:

```bash
terraform output -raw jenkins_admin_password
terraform output -raw argocd_admin_password
terraform output -raw grafana_admin_password
```

### Одноразове налаштування після першого apply

1. `terraform output -raw ecr_repository_url` → перевірити/оновити `charts/django-app/values.yaml`
   (`image.repository`), якщо URL відрізняється від значення за замовчуванням.
2. У Jenkins (Manage Jenkins → Credentials) додати `gitops-git-credentials` — username + GitHub PAT з
   правом push у гілку `var.git_target_revision` (за замовчуванням `main`) цього репозиторію. Без цього
   pipeline не зможе пушити оновлений тег образу.
3. Створити Jenkins pipeline job, що використовує `Django/Jenkinsfile`.

## Видалення (⚠️ порядок важливий)

`terraform destroy` видаляє **все**, включно з S3-бакетом і DynamoDB-таблицею стейту — якщо вони підуть
першими (або посеред процесу), Terraform втратить доступ до стейту решти ресурсів. Тому:

```bash
terraform destroy -target=module.monitoring -target=module.argo_cd -target=module.jenkins \
  -target=module.rds -target=kubernetes_secret.django_app -target=kubernetes_namespace.django_app
terraform destroy -target=module.eks -target=module.ecr -target=module.vpc
# s3-backend видаляти останнім, окремо, і лише якщо проєкт більше не потрібен:
terraform destroy -target=module.s3_backend
```

Або простіше: один `terraform destroy` для всього, КРІМ `module.s3_backend`, а бакет/таблицю прибрати
вручну через AWS Console/CLI наостанок, коли стейт більше не потрібен.

## Безпека

- **Мережа**: EKS-ноди - лише в приватних підмережах; RDS - `publicly_accessible = false`, security
  group приймає підключення лише від `module.eks.cluster_security_group_id` (жодного CIDR-доступу).
- **Секрети**: пароль RDS, пароль Jenkins-адміна, пароль Grafana-адміна, `DJANGO_SECRET_KEY` -
  генеруються `random_password` у Terraform, ніколи не хардкодяться в коді. Для Django-застосунку
  `POSTGRES_PASSWORD`/`DJANGO_SECRET_KEY` живуth у Kubernetes `Secret` (`kubernetes_secret.django_app`,
  main.tf), а не в Git-трекованому `charts/django-app/values.yaml`/`ConfigMap` — на відміну від
  попередніх домашніх завдань, де ці значення лежали у відкритому ConfigMap.
- **IAM**: Jenkins Kaniko-агент і EBS CSI driver отримують тимчасові AWS-креденшели через IRSA (OIDC),
  без статичних access key/secret key.
- **ECR**: repository policy обмежена принципалом акаунта; lifecycle policy автоматично видаляє
  untagged-образи (14 днів) і залишає не більше 20 останніх образів.
- **Terraform state**: S3-бакет із versioning, AES256 SSE, повним блокуванням публічного доступу,
  lifecycle-правилом на видалення старих версій стейту.

## Стабільність і автомасштабування

- `charts/django-app` містить `startupProbe`/`livenessProbe`/`readinessProbe`: liveness/startup
  навмисно б'ють у легкий `/healthz/` (не чіпає БД), щоб тимчасова недоступність RDS не спричиняла
  каскадні рестарти подів; readiness б'є в `/` (виконує запит до БД) — под не отримає трафік, поки
  підключення до БД не підтверджене.
- HPA (`autoscaling/v2`) масштабує Django-под 2→6 реплік за CPU (70%) на основі метрик
  `metrics-server` (EKS addon).
- Prometheus + Grafana (kube-prometheus-stack) дають готові дашборди для кластера/нод/подів "з коробки"
  (kube-state-metrics + node-exporter).

## Рекомендації ментора з попередніх занять - що застосовано в цьому проєкті

- **lesson-7**: додано liveness/readiness/startup probes для Django-подів (`charts/django-app`).
- **lesson-5**:
  - додано `aws_ecr_lifecycle_policy` (`modules/ecr`) і `aws_s3_bucket_lifecycle_configuration`
    (`modules/s3-backend`);
  - розширено ECR repository policy діями `ecr:DescribeRepositories`, `ecr:GetRepositoryPolicy`,
    `ecr:ListImages`, `ecr:DescribeImages`;
  - усі значення, які раніше були захардкоджені в `main.tf` (не лише `bucket_name`), тепер проходять
    через `variables.tf`.

## Відповідність критеріїв оцінювання

| Критерій | Де реалізовано |
|---|---|
| Коректна архітектура (20) | `modules/vpc`, `modules/eks`, `modules/rds`, `modules/ecr` - VPC з public/private підмережами, EKS з managed node group, RDS у приватній мережі |
| Безпека: VPC, IAM, SG (20) | приватні підмережі для нод/RDS, IRSA замість статичних ключів, SG bez CIDR-доступу до RDS, секрети через `random_password`+`kubernetes_secret`, S3 public access block |
| Застосунок в AWS з CI/CD (30) | `Django/Jenkinsfile` (Kaniko→ECR) + `modules/argo_cd` (App-of-Apps, автосинхронізація з Git) |
| Моніторинг та автомасштабування (20) | `modules/monitoring` (Prometheus+Grafana), HPA + `metrics-server` addon |
| Документація (10) | цей README + коментарі в коді щодо нетривіальних рішень |
