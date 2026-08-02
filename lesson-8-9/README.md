# Lesson 8-9 — Jenkins + Argo CD (Helm + Terraform) — CI/CD для Django

Повний CI/CD-процес для Django-застосунку (з lesson-4) поверх EKS-кластера
(lesson-7): Jenkins збирає Docker-образ, пушить його в Amazon ECR й оновлює
тег у Helm chart, а Argo CD підхоплює цю зміну з Git і автоматично
синхронізує кластер.

## Архітектура CI/CD

```mermaid
flowchart LR
    Dev[Розробник] -->|git push app/**| Repo[(Git репозиторій\nlesson-8-9/)]
    Repo -->|webhook / poll| Jenkins[Jenkins\n(Kubernetes agent)]

    subgraph K8s[Kubernetes agent pod]
        Kaniko[Kaniko\nbuild + push]
        Git[git\ncontainer]
    end

    Jenkins --> Kaniko
    Kaniko -->|docker push :sha, :latest\nauth через IRSA| ECR[(Amazon ECR\ndjango-app)]
    Jenkins --> Git
    Git -->|sed image.tag\ngit commit + push main| Repo

    Repo -->|watch charts/django-app| ArgoCD[Argo CD\nApplication]
    ArgoCD -->|automated sync\nprune + selfHeal| EKS[(EKS\ndjango-app namespace)]
    ECR -->|imagePullPolicy\nnode IAM role| EKS
```

1. Розробник пушить зміни в `app/` (Django код або `Dockerfile`).
2. Jenkins pipeline (`app/Jenkinsfile`) стартує на Kubernetes-агенті з
   pod-темплейтом `kaniko` (контейнери `kaniko` + `git`, налаштовані через
   JCasC у `modules/jenkins/values.yaml`).
3. Kaniko збирає образ з `app/Dockerfile` і пушить у ECR під двома тегами:
   коротким SHA коміту та `latest`. Авторизація в ECR — через IRSA
   (service account `jenkins-agent` з IAM-роллю на push у конкретний
   репозиторій), без docker config secret і без статичних AWS-ключів.
4. Той самий pipeline оновлює `image.tag` у
   `charts/django-app/values.yaml` і пушить коміт у `main`.
5. Argo CD `Application` (`modules/argo_cd/charts`) стежить за цим шляхом у
   репозиторії й має `syncPolicy.automated` (`prune: true`, `selfHeal: true`)
   — тому автоматично застосовує оновлений Helm chart у кластері без
   ручного `helm upgrade`.

## Структура проєкту

```
lesson-8-9/
│
├── main.tf                  # Підключення всіх модулів
├── backend.tf                # S3 + DynamoDB бекенд для стейту
├── variables.tf               # Змінні кореневого модуля
├── outputs.tf                 # URL Jenkins/Argo CD, ECR, EKS тощо
│
├── app/                       # Django-застосунок (перенесено з lesson-4)
│   ├── Dockerfile
│   ├── Jenkinsfile            # CI pipeline: build → push ECR → update Helm tag → push Git
│   └── ...
│
├── charts/
│   └── django-app/            # Helm chart застосунку (те, за чим стежить Argo CD)
│       ├── templates/
│       │   ├── deployment.yaml
│       │   ├── service.yaml
│       │   ├── configmap.yaml
│       │   └── hpa.yaml
│       ├── Chart.yaml
│       └── values.yaml        # image.tag тут оновлює Jenkins
│
└── modules/
    ├── s3-backend/             # S3 + DynamoDB для Terraform state
    ├── vpc/                    # Data-source lookup існуючої VPC (lesson-5), нічого не створює
    ├── ecr/                    # ECR-репозиторій django-app
    ├── eks/                    # EKS-кластер, metrics-server
    │   ├── eks.tf
    │   ├── oidc.tf                    # IAM OIDC provider (потрібен для IRSA)
    │   ├── aws_ebs_csi_driver.tf      # EKS addon aws-ebs-csi-driver (+ IRSA роль)
    │   ├── variables.tf
    │   └── outputs.tf
    ├── jenkins/                 # Helm-реліз Jenkins через Terraform
    │   ├── jenkins.tf            # helm_release + IRSA SA "jenkins-agent" (push в ECR)
    │   ├── variables.tf
    │   ├── providers.tf          # kubernetes/helm провайдери (exec: aws eks get-token)
    │   ├── values.yaml           # JCasC: Kubernetes cloud, pod template "kaniko" (kaniko+git)
    │   └── outputs.tf
    └── argo_cd/                 # Helm-реліз Argo CD через Terraform
        ├── argocd.tf             # helm_release argo-cd + helm_release app-of-apps (charts/)
        ├── variables.tf
        ├── providers.tf
        ├── values.yaml
        ├── outputs.tf
        └── charts/                # Локальний Helm chart, що створює Application/Repository
            ├── Chart.yaml
            ├── values.yaml         # список applications, repositories
            └── templates/
                ├── application.yaml
                └── repository.yaml
```

> Примітка щодо `modules/argo_cd`: у завданні файл Helm-релізу Argo CD
> названо `jenkins.tf` — це, вочевидь, технічна помилка копіювання зі
> списку модуля `jenkins/` (в описі поруч написано "Helm release для
> Jenkins"). У цьому репозиторії відповідний файл названо `argocd.tf`,
> зміст — Helm-реліз саме Argo CD.

## Передумови

- Розгорнуті `lesson-5` (VPC) та `lesson-7` (ECR, EKS) **або** цей модуль
  створює власні ECR/EKS з нуля (використовує ту саму VPC з lesson-5, як і
  lesson-7) — окремо піднімати lesson-7 не обов'язково.
- `terraform >= 1.5`, `aws` CLI (з правами на VPC/EKS/ECR/IAM/S3/DynamoDB),
  `kubectl`, `helm`, `docker` — для локальної перевірки.
- Git-репозиторій (fork цього репо або окремий GitOps-репозиторій), у
  `var.git_repo_url` — той, за яким стежитиме Argo CD і в який пушитиме
  Jenkins.

## 1. Bootstrap бекенду (перший запуск)

```bash
cd lesson-8-9
mv backend.tf backend.tf.disabled
terraform init
terraform apply -target=module.s3_backend
mv backend.tf.disabled backend.tf
terraform init -migrate-state
```

## 2. Розгортання інфраструктури

```bash
terraform plan
terraform apply
```

Це створює: S3/DynamoDB для стейту, ECR-репозиторій `django-app`,
EKS-кластер із OIDC-провайдером (IRSA), EBS CSI driver addon разом з
явним default StorageClass `gp3` (не покладаємось на дефолтний `gp2`,
якого новіші версії EKS можуть не створювати автоматично), Jenkins
(namespace `jenkins`) і Argo CD (namespace `argocd`) через `helm_release`.

## 3. Доступ до кластера

```bash
aws eks update-kubeconfig --region us-west-2 --name lesson-8-9-eks
kubectl get nodes
kubectl get pods -n jenkins
kubectl get pods -n argocd
```

## 4. Бутстрап значень (одноразово, після першого apply)

Helm chart у Git повинен мати правильний `image.repository`, а Argo CD —
знати справжній URL вашого репозиторію:

```bash
ECR_URL=$(terraform output -raw ecr_repository_url)
sed -i "s|repository:.*|repository: ${ECR_URL}|" ../lesson-8-9/charts/django-app/values.yaml
git add charts/django-app/values.yaml
git commit -m "chore: set ECR repository URL for django-app chart"
git push origin main
```

Якщо `var.git_repo_url` відрізняється від дефолтного плейсхолдера —
задайте його перед `terraform apply` (`-var git_repo_url=...`), інакше Argo
CD Application вкаже на неіснуючий репозиторій.

## 5. Доступ до Jenkins

```bash
terraform output -raw jenkins_url_command | bash      # EXTERNAL-IP LoadBalancer
```

Логін: `admin` / пароль з `var.jenkins_admin_password` (за замовчуванням
`changeMe123!` — **обов'язково змінити** перед реальним використанням).

Налаштування, які потрібно зробити один раз в UI Jenkins:

1. **Manage Jenkins → Credentials** — додати `usernamePassword` credential
   з `id = gitops-git-credentials` (GitHub username + Personal Access
   Token з правом `repo`, потрібен для push у `main`).
2. Створити Pipeline job (або Multibranch Pipeline), що вказує на
   `app/Jenkinsfile` у цьому репозиторії, гілка `main`. Захист від
   нескінченного циклу (build → коміт `image.tag` → тригер → build...)
   реалізовано в самому `app/Jenkinsfile` (stage `Checkout` читає
   `git log -1 --pretty=%B`, і якщо повідомлення коміту містить
   `[skip ci]` — стадії Build/Push і Update повністю пропускаються через
   `when { expression { env.SKIP_CI != 'true' } } `). Додатково можна
   (не обов'язково) обмежити SCM webhook/poll лише шляхом `app/**`, щоб
   такі pipeline-запуски взагалі не стартували.

## 6. Доступ до Argo CD

```bash
terraform output -raw argocd_url_command | bash
terraform output -raw argocd_initial_admin_password_command | bash
```

Логін: `admin` / пароль з команди вище (або bcrypt-хеш з
`var.admin_password_bcrypt`, якщо задавали власний).

Перевірка синхронізації:

```bash
kubectl get applications -n argocd
kubectl get application django-app -n argocd -o jsonpath='{.status.sync.status} {.status.health.status}{"\n"}'
```

## 7. CI/CD у дії

1. Змінити щось у `app/` (наприклад, `app/core/views.py`) і запушити в
   `main`.
2. Jenkins збирає образ Kaniko, пушить `ECR:<sha7>` і `ECR:latest`.
3. Jenkins оновлює `charts/django-app/values.yaml` (`image.tag: <sha7>`) і
   пушить у `main`.
4. Argo CD (за замовчуванням синк кожні ~3 хв, або миттєво через webhook
   `/api/webhook`) бачить зміну, синхронізує `Application django-app` —
   `kubectl rollout status deployment/django-app-django-app -n django-app`
   покаже новий образ.

## Перевірка перед комітом

Виконано локально (без реального `terraform apply`/`helm install`, оскільки
для цього потрібні AWS-креденшели й реальний EKS-кластер):

- `terraform fmt -recursive` — форматування кореневого модуля та всіх
  `modules/*`.
- `terraform validate` — синтаксична й структурна коректність кожного
  модуля (`s3-backend`, `vpc`, `ecr`, `eks`, `jenkins`, `argo_cd`) і
  кореневого конфігу.
- `helm lint` / `helm template` — для `charts/django-app` і для
  `modules/argo_cd/charts` (App-of-Apps).

Повний `terraform plan`/`apply` та реальний запуск Jenkins pipeline **не
виконувались** — для цього потрібні: AWS-креденшели з правами на
EKS/ECR/IAM/S3/DynamoDB, реальний git-репозиторій (fork) для
`var.git_repo_url` і зовнішній доступ до кластера. Якщо потрібно розгорнути
й прогнати pipeline "наживо" — скажіть, які доступи (AWS-акаунт/креденшели,
URL git-репозиторію для GitOps) використовувати.

## Примітка щодо безпеки

- Jenkins-агент (Kaniko) і EBS CSI driver отримують AWS-права виключно
  через IRSA (тимчасові STS-креденшели прив'язані до Kubernetes
  ServiceAccount) — жодних довгоживучих AWS access key/secret key в
  Jenkins чи в кластері немає.
- `POSTGRES_PASSWORD`/`DJANGO_SECRET_KEY` залишаються в `ConfigMap`
  `charts/django-app` (успадковано з lesson-7) — у production варто
  перенести їх у Kubernetes `Secret` або AWS Secrets Manager.
- `jenkins_admin_password` і `admin_password_bcrypt` (Argo CD) — позначені
  `sensitive` у Terraform, але все одно за замовчуванням мають placeholder
  значення; змінити перед реальним застосуванням.

## Примітка щодо вартості

EKS-кластер, worker-вузли (EC2), Load Balancer'и для Jenkins і Argo CD —
платні ресурси AWS. Рекомендується виконувати `terraform destroy` одразу
після перевірки завдання:

```bash
terraform destroy
```
